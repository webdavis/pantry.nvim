local t = require("test.testutil")
local copies = require("pantry.clipboard.git")
local eq = t.eq

local in_repo = function(answers, last_line)
  local path = "/work/app/lua/a.lua"
  local ctx = { path = path, real_path = path, first_line = 3, last_line = last_line or 3, typed = {} }
  ctx.git = function(args, stdin)
    table.insert(ctx.typed, stdin)
    return answers[table.concat(args, " ")]
  end
  return ctx
end

local tracked = "--literal-pathspecs ls-tree -z --full-name abc123 -- a.lua"

local github = function(remote)
  return {
    [tracked] = "100644 blob abcd\tlua/a.lua\0",
    ["rev-parse HEAD"] = "abc123",
    ["config --get remote.origin.url"] = remote,
    ["branch -r --contains abc123"] = "origin/main",
  }
end

local blamed = function(output, fileformat, endofline, answers)
  answers = vim.tbl_extend("force", answers or {}, { ["blame -L 3,3 --porcelain --contents - -- a.lua"] = output })
  local ctx = in_repo(answers)
  ctx.read_buffer = function()
    return { "one", "two", "three" }, fileformat or "unix", endofline ~= false
  end
  return ctx
end

t.describe("clipboard git", function()
  t.it("github_link copies a GitHub link to the line at the current commit", function()
    local link = copies.github_link.text(in_repo(github("git@github.com:owner/repo.git")))

    eq("https://github.com/owner/repo/blob/abc123/lua/a.lua#L3", link)
  end)

  t.it("github_link builds the link without a deprecation warning", function()
    local real, deprecated = vim.deprecate, {}
    vim.deprecate = function(name)
      table.insert(deprecated, name)
    end
    local ok, err = pcall(copies.github_link.text, in_repo(github("git@github.com:owner/repo.git")))
    vim.deprecate = real
    assert(ok, err)

    eq({}, deprecated)
  end)

  t.it("github_link copies the link to a commit no remote branch has, and warns it is not pushed yet", function()
    local answers = github("git@github.com:owner/repo.git")
    answers["branch -r --contains abc123"] = ""

    local link, _, _, warning = copies.github_link.text(in_repo(answers))

    eq("https://github.com/owner/repo/blob/abc123/lua/a.lua#L3", link)
    eq("the commit is not pushed yet", warning)
  end)

  t.it(
    "github_link warns when the buffer has unsaved changes, after the warning that the commit is not pushed",
    function()
      local unpushed = github("git@github.com:owner/repo.git")
      unpushed["branch -r --contains abc123"] = ""
      local edited, both = in_repo(github("git@github.com:owner/repo.git")), in_repo(unpushed)
      edited.modified, both.modified = true, true

      eq("the buffer has unsaved changes", select(4, copies.github_link.text(edited)))
      eq("the commit is not pushed yet, the buffer has unsaved changes", select(4, copies.github_link.text(both)))
    end
  )

  t.it("github_link gives no warning for a pushed commit", function()
    eq(nil, select(4, copies.github_link.text(in_repo(github("git@github.com:owner/repo.git")))))
  end)

  t.it("github_lines copies a GitHub link to the selected lines", function()
    local copy = copies.github_lines

    local link = copy.text(in_repo(github("git@github.com:owner/repo.git"), 5))

    eq("x", copy.mode)
    eq("https://github.com/owner/repo/blob/abc123/lua/a.lua#L3-L5", link)
  end)

  t.it("a GitHub link escapes reserved characters in the file path", function()
    local answers = github("git@github.com:owner/repo.git")
    answers["--literal-pathspecs ls-tree -z --full-name abc123 -- note#1.lua"] =
      "100644 blob abcd\tmy folder/note#1.lua\0"
    local ctx = in_repo(answers)
    ctx.real_path = "/work/app/my folder/note#1.lua"

    local link = copies.github_link.text(ctx)

    eq("https://github.com/owner/repo/blob/abc123/my%20folder/note%231.lua#L3", link)
  end)

  t.it("an HTTPS remote, with or without .git, gives the same link", function()
    for _, remote in ipairs({ "https://github.com/owner/repo.git", "https://github.com/owner/repo" }) do
      local link = copies.github_link.text(in_repo(github(remote)))

      eq("https://github.com/owner/repo/blob/abc123/lua/a.lua#L3", link)
    end
  end)

  t.it("a remote that is not on GitHub is a miss", function()
    for _, remote in ipairs({ "git@example.com:owner/repo.git", "git@notgithub.com:owner/repo.git" }) do
      local ctx = in_repo(github(remote))

      eq({ nil, "the origin remote is not on GitHub" }, { copies.github_link.text(ctx) })
    end
  end)

  t.it("a repository with no origin remote has no GitHub link, and says so", function()
    eq({ nil, "the repository has no origin remote" }, { copies.github_link.text(in_repo(github(nil))) })
  end)

  t.it("a file outside a git repository has no GitHub link", function()
    eq({ nil, "the file is not in a git repository" }, { copies.github_link.text(in_repo({})) })
  end)

  t.it("a repository with no commit has no GitHub link, and says so", function()
    local ctx = in_repo({ ["rev-parse --git-dir"] = ".git" })

    eq({ nil, "the repository has no commit yet" }, { copies.github_link.text(ctx) })
  end)

  t.it("a file absent from the linked commit has no GitHub link", function()
    local answers = github("git@github.com:owner/repo.git")
    answers[tracked] = nil

    eq({ nil, "the file is not in this commit" }, { copies.github_link.text(in_repo(answers)) })
  end)

  t.it("commit copies the SHA of the commit that last changed the line", function()
    eq("abc123def", copies.commit.text(blamed("abc123def 3 3 1\nauthor Someone")))
  end)

  t.it("the blame reads the buffer as it is now, so lines you have not saved count", function()
    local ctx = blamed("abc123def 3 3 1")

    copies.commit.text(ctx)

    eq({ "one\ntwo\nthree\n" }, ctx.typed)
  end)

  t.it("a line that is not committed yet, or a file git does not know, has no SHA", function()
    local zeros = ("0"):rep(40) .. " 3 3 1"

    local known = { ["rev-parse --git-dir"] = ".git", ["rev-parse --verify --quiet HEAD"] = "abc123" }

    eq({ nil, "the line is not committed yet" }, { copies.commit.text(blamed(zeros)) })
    eq({ nil, "git has no commit for this line" }, { copies.commit.text(blamed(nil, nil, nil, known)) })
  end)

  t.it("commit says when the file is not in a git repository, or the repository has no commit", function()
    local empty = { ["rev-parse --git-dir"] = ".git" }

    eq({ nil, "the file is not in a git repository" }, { copies.commit.text(blamed(nil)) })
    eq({ nil, "the repository has no commit yet" }, { copies.commit.text(blamed(nil, nil, nil, empty)) })
  end)

  t.it("the text sent to blame ends its lines the way the file does", function()
    local with_eol = blamed("abc123def 3 3 1", "dos", true)
    local without_eol = blamed("abc123def 3 3 1", "dos", false)

    copies.commit.text(with_eol)
    copies.commit.text(without_eol)

    eq({ "one\r\ntwo\r\nthree\r\n", "one\r\ntwo\r\nthree" }, { with_eol.typed[1], without_eol.typed[1] })
  end)

  t.it("commit blames the real file when the buffer's file is a symlink", function()
    local ctx = blamed("abc123def 3 3 1")
    ctx.path, ctx.real_path = "/home/me/notes.lua", "/work/app/lua/a.lua"

    eq("abc123def", copies.commit.text(ctx))
  end)

  t.it("github_link links to the real file when the buffer's file is a symlink", function()
    local ctx = in_repo(github("git@github.com:owner/repo.git"))
    ctx.path = "/home/me/notes.lua"

    eq("https://github.com/owner/repo/blob/abc123/lua/a.lua#L3", copies.github_link.text(ctx))
  end)
end)

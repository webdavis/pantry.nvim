local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving()
local eq = t.eq

local repo_with = function(marker)
  local repo = s.folder()
  n.fn.mkdir(repo .. "/.git/" .. marker, "p")
  return repo
end

local changed_in = function(folder, name)
  local path = s.file(folder, name or "note.txt")
  s.open(path)
  s.change()
  return path
end

t.describe("autosave auto", function()
  Helpers.new_child()

  t.it("auto saves a file when no rule turns it down", function()
    s.setup({ mode = "auto" })
    local path = s.changed_file()
    eq(true, s.status().saves)
    s.leave()
    eq({ "changed" }, s.on_disk(path))
  end)

  t.it("auto holds while the file's repository is in a rebase", function()
    s.setup({ mode = "auto" })
    local path = changed_in(repo_with("rebase-merge"))
    eq({ mode = "auto", saves = false, reason = "a git rebase is in progress", pending = false }, s.status())
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("auto holds during a merge in a linked worktree", function()
    s.setup({ mode = "auto" })
    local main = s.folder()
    n.fn.mkdir(main .. "/.git/worktrees/linked", "p")
    n.fn.writefile({}, main .. "/.git/worktrees/linked/MERGE_HEAD")
    local linked = s.folder()
    n.fn.writefile({ "gitdir: " .. main .. "/.git/worktrees/linked" }, linked .. "/.git")
    local path = changed_in(linked)
    eq("a git merge is in progress", s.status().reason)
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("auto holds a buffer that has conflict markers", function()
    s.setup({ mode = "auto" })
    local path = s.file(s.folder(), "note.txt")
    s.open(path)
    s.change({ "<<<<<<< ours", "a", "=======", "b", ">>>>>>> theirs" })
    eq("the buffer has conflict markers", s.status().reason)
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("auto holds a file under a path in paths.off", function()
    local folder = s.folder()
    s.setup({ mode = "auto", paths = { off = { folder .. "/config/**" } } })
    n.fn.mkdir(folder .. "/config", "p")
    local held = changed_in(folder .. "/config")
    s.leave()
    local saved = changed_in(folder)
    s.leave()
    eq({ { "on disk" }, { "changed" } }, { s.on_disk(held), s.on_disk(saved) })
  end)

  t.it("auto saves only under paths.on once any is listed", function()
    local folder = s.folder()
    s.setup({ mode = "auto", paths = { on = { folder .. "/notes/**" } } })
    n.fn.mkdir(folder .. "/notes", "p")
    local saved = changed_in(folder .. "/notes")
    s.leave()
    local held = changed_in(folder)
    eq("the file is outside paths.on", s.status().reason)
    s.leave()
    eq({ { "changed" }, { "on disk" } }, { s.on_disk(saved), s.on_disk(held) })
  end)

  t.it("when decides before every other rule", function()
    n.exec_lua([[
    require("pantry").setup({
      autosave = {
        mode = "auto",
        when = function(buf)
          if vim.api.nvim_buf_get_name(buf):find("always", 1, true) then
            return true
          end
        end,
      },
    })
  ]])
    local repo = repo_with("rebase-merge")
    local forced = changed_in(repo, "always.txt")
    s.leave()
    local held = changed_in(repo, "other.txt")
    s.leave()
    eq({ { "changed" }, { "on disk" } }, { s.on_disk(forced), s.on_disk(held) })
  end)

  t.it("mode = 'on' saves during a rebase, since the rules belong to auto", function()
    s.setup({ mode = "on" })
    local path = changed_in(repo_with("rebase-merge"))
    s.leave()
    eq({ "changed" }, s.on_disk(path))
  end)
end)

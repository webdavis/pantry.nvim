local t = require("test.testutil")
local changed = require("pantry.foyer.changed")
local git = require("pantry.foyer.git")
local repository = require("tests.helpers.foyer").repository
local tools = require("pantry.foyer.tools")
local eq = t.eq

t.describe("foyer tools", function()
  local run = function(argv, cwd)
    local result
    tools.run(argv, cwd, function(answer)
      result = answer
    end)
    vim.wait(5000, function()
      return result ~= nil
    end)
    return result
  end

  t.it("a command runs in the folder it is given and answers with its exit code and output", function()
    local folder = vim.uv.fs_realpath(vim.fs.dirname(vim.fn.tempname()))
    local result = run({ "sh", "-c", "pwd; echo oops >&2; exit 3" }, folder)
    eq({ 3, folder, "oops\n" }, { result.code, vim.uv.fs_realpath(vim.trim(result.stdout)), result.stderr })
  end)

  t.it("a command that cannot start answers with the error, without where Neovim raised it", function()
    eq(true, vim.startswith(run({ "pantry-no-such-program" }, vim.fn.getcwd()).error, "ENOENT"))
  end)

  t.it("git is asked in the background which of the given files it ignores", function()
    local root = repository("main", { [".gitignore"] = { "*.log" } })
    local answer

    tools.ignored(root, { root .. "/a.log", root .. "/b.lua" }, function(ignored)
      answer = ignored
    end)
    eq(nil, answer)
    vim.wait(5000, function()
      return answer ~= nil
    end)

    eq({ [root .. "/a.log"] = true }, answer)
  end)

  t.it("git status lists each untracked file inside a new folder", function()
    local root = repository("main", { ["tracked.txt"] = { "first" } })
    vim.fn.mkdir(root .. "/new")
    vim.fn.writefile({ "one" }, root .. "/new/one.txt")
    vim.fn.writefile({ "two" }, root .. "/new/two.txt")
    local answer

    tools.git(root, git.status, function(result)
      answer = result
    end)
    vim.wait(5000, function()
      return answer ~= nil
    end)

    eq({
      { path = root .. "/new/one.txt", status = "??", word = "new" },
      { path = root .. "/new/two.txt", status = "??", word = "new" },
    }, changed.files(answer, root))
  end)

  t.it("a question to git that cannot start answers with nothing", function()
    local path = vim.env.PATH
    t.finally(function()
      vim.env.PATH = path
    end)
    vim.env.PATH = ""
    local answers = {}

    tools.git("/repo", { "status" }, function(answer)
      table.insert(answers, answer or "nothing")
    end)
    tools.ignored("/repo", { "/repo/a.log" }, function(ignored)
      table.insert(answers, ignored or "nothing")
    end)

    eq({ "nothing", "nothing" }, answers)
  end)
end)

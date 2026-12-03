local t = require("test.testutil")
local eq = t.eq

t.describe("foyer tools", function()
  local run = function(argv, cwd)
    local result
    require("pantry.foyer.tools").run(argv, cwd, function(answer)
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
    local root = vim.uv.fs_realpath(vim.fs.dirname(vim.fn.tempname())) .. "/ignore-repo"
    vim.fn.mkdir(root, "p")
    vim.system({ "git", "init", "--quiet", root }):wait()
    vim.fn.writefile({ "*.log" }, root .. "/.gitignore")
    local answer
    require("pantry.foyer.tools").ignored(root, { root .. "/a.log", root .. "/b.lua" }, function(ignored)
      answer = ignored
    end)
    eq(nil, answer)
    vim.wait(5000, function()
      return answer ~= nil
    end)
    eq({ [root .. "/a.log"] = true }, answer)
  end)

  t.it("a question to git that cannot start answers with nothing", function()
    local path = vim.env.PATH
    t.finally(function()
      vim.env.PATH = path
    end)
    vim.env.PATH = ""
    local tools = require("pantry.foyer.tools")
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

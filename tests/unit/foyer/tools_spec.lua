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
end)

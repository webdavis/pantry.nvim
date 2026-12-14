local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

t.describe("packtools long builds from the command line", function()
  local home

  t.before_each(function()
    home = repos.home()
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("names a build still running on stderr at the interval given and keeps stdout to the JSON", function()
    local repo = repos.repository(home, "slow", { ["plugin/slow.lua"] = { "vim.g.slow = true" } })
    local release = home .. "/release"
    local wait = "i=0; until [ -e %q ] || [ $i -ge 100 ]; do sleep 0.1; i=$((i+1)); done"
    local build = { "sh", "-c", wait:format(release) }
    vim.fn.writefile({
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      ("require('pantry.packtools').setup({ plugins = { { src = %q, build = %s } } })"):format(
        repo,
        vim.inspect(build)
      ),
    }, home .. "/init.lua")
    local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua" }
    vim.list_extend(argv, { "+lua require('pantry.packtools').json('restore', { progress_seconds = 1 })", "+qa" })
    local stderr = ""
    local restoring = vim.system(argv, {
      env = repos.xdg(home),
      text = true,
      stderr = function(_, data)
        stderr = stderr .. (data or "")
      end,
    })

    local told = vim.wait(10000, function()
      return stderr:find("packtools: still building slow (1s)", 1, true) ~= nil
    end, 20)
    vim.fn.writefile({}, release)
    local done = restoring:wait()

    t.eq({ true, 0, '[{"build":"done","plugin":"slow"}]\n' }, { told, done.code, done.stdout })
  end)
end)

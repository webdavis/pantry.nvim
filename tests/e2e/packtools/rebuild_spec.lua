local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

t.describe("packtools builds cut off before they finished", function()
  local home

  t.before_each(function()
    home = repos.home()
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("finishes a build killed mid-run when restore runs", function()
    local repo = repos.repository(home, "killed", { ["plugin/killed.lua"] = { "vim.g.killed = true" } })
    local build = "if [ -e started ]; then echo built > built.txt; else echo $$ > started; exec sleep 600; fi"
    vim.fn.writefile({
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      ("require('pantry.packtools').setup({ plugins = { { src = %q, build = %q } } })"):format(repo, build),
    }, home .. "/init.lua")
    local started = home .. "/data/nvim/site/pack/core/opt/killed/started"
    local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua" }
    local first = vim.system(argv, { env = repos.xdg(home) })
    vim.wait(120000, function()
      return vim.uv.fs_stat(started) ~= nil
    end, 20)
    first:kill(9)
    first:wait()
    t.finally(function()
      vim.uv.kill(tonumber(vim.fn.readfile(started)[1]), 9)
    end)

    local restore = "+lua require('pantry.packtools').json('restore')"
    local restored =
      vim.system(vim.list_extend(argv, { restore, "+qa" }), { env = repos.xdg(home), text = true }):wait()

    t.eq({ 0, '[{"build":"done","plugin":"killed"}]\n', { "built" } }, {
      restored.code,
      restored.stdout,
      vim.fn.readfile(home .. "/data/nvim/site/pack/core/opt/killed/built.txt"),
    })
  end)

  t.it("fails a build stopped by a signal and runs it again at the next restore", function()
    local repo = repos.repository(home, "killed", { ["plugin/killed.lua"] = { "vim.g.killed = true" } })
    local configure = function(build)
      vim.fn.writefile({
        ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
        ("require('pantry.packtools').setup({ plugins = { { src = %q, build = %s } } })"):format(repo, build),
      }, home .. "/init.lua")
    end
    local restore = function()
      local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua" }
      vim.list_extend(argv, { "+lua require('pantry.packtools').json('restore')", "+qa" })
      local done = vim.system(argv, { env = repos.xdg(home), text = true }):wait()
      return { done.code, done.stdout }
    end
    configure([[{ "sh", "-c", "kill -TERM $$" }]])
    local killed = restore()
    local recorded = vim.fn.filereadable(home .. "/state/nvim/packtools/builds.json")
    configure([[{ "sh", "-c", "echo built > built.txt" }]])

    t.eq({
      { 1, '[{"build":"stopped by signal 15","message":"its build step failed","plugin":"killed"}]\n' },
      0,
      { 0, '[{"build":"done","plugin":"killed"}]\n' },
    }, { killed, recorded, restore() })
  end)
end)

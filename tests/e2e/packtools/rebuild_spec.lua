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
    vim.fn.writefile({
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      ("require('pantry.packtools').setup({ plugins = { { src = %q, build = 'sleep 2; echo built > built.txt' } } })"):format(
        repo
      ),
    }, home .. "/init.lua")
    local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua" }
    local first = vim.system(argv, { env = repos.xdg(home) })
    vim.wait(5000, function()
      return vim.uv.fs_stat(home .. "/data/nvim/site/pack/core/opt/killed") ~= nil
    end)
    first:kill(9)
    first:wait()

    local restore = "+lua require('pantry.packtools').json('restore')"
    local restored =
      vim.system(vim.list_extend(argv, { restore, "+qa" }), { env = repos.xdg(home), text = true }):wait()

    t.eq({ 0, '[{"build":"done","plugin":"killed"}]\n', { "built" } }, {
      restored.code,
      restored.stdout,
      vim.fn.readfile(home .. "/data/nvim/site/pack/core/opt/killed/built.txt"),
    })
  end)
end)

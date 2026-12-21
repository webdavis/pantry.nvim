local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

t.describe("packtools on a Neovim that deprecates old calls", function()
  t.it("starts without a deprecation message", function()
    local home = repos.home()
    t.finally(function()
      vim.fn.delete(home, "rf")
    end)
    vim.fn.writefile({
      ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
      "require('pantry.packtools').setup({ plugins = {} })",
    }, home .. "/init.lua")

    local started = vim
      .system({ vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+qa" }, { env = repos.xdg(home), text = true })
      :wait()

    t.eq({ 0, nil }, { started.code, (started.stdout .. started.stderr):match("[^\n]*deprecated[^\n]*") })
  end)
end)

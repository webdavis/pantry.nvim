local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ plugins = { { src = %q, when = "startup" } } })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

t.describe("packtools reports from the command line", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("gives the plugin folder's bytes on disk and the total", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { string.rep("x", 999) } })
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")

    local rows = vim.json.decode(nvim(home, "require('pantry.packtools').json('size')").stdout)

    t.eq(
      { "first", true, "total", rows[1].bytes },
      { rows[1].plugin, rows[1].bytes > 1000, rows[2].plugin, rows[2].bytes }
    )
  end)
end)

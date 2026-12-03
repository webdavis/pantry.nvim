local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local long = ("a"):rep(25)

local setup = function()
  n.api.nvim_buf_set_lines(0, 0, -1, false, { long })
  n.exec_lua([[require("pantry.linelimit").setup()]])
end

t.describe("linelimit colorcolumn", function()
  Helpers.new_child()

  t.it("the colorcolumn stripe is hidden and its limit still used", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+3", { win = 0 })
    setup()
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long .. " +3", screen.line(1))
  end)

  t.it("disable() puts the colorcolumn back", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+3", { win = 0 })
    setup()
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq("+3", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long, screen.line(1))
  end)

  t.it("a colorcolumn set later is hidden and used", function()
    setup()
    n.command("setlocal colorcolumn=21")
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long .. " +5", screen.line(1))
  end)

  t.it("a split keeps the limit from colorcolumn", function()
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    n.command("split")
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long .. " +5", screen.line(1))
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq("21", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
  end)

  t.it("clearing colorcolumn removes its limit", function()
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    n.command("setlocal colorcolumn=")
    eq(long, screen.line(1))
  end)

  t.it("a skipped window keeps its colorcolumn", function()
    n.api.nvim_set_option_value("buftype", "nofile", { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    eq("21", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
  end)

  t.it("a colorcolumn set during startup after setup is hidden", function()
    n.clear({
      args = {
        "-u",
        "scripts/minimal_init.lua",
        "-c",
        [[lua require("pantry.linelimit").setup(); vim.o.colorcolumn = "21"]],
      },
    })
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
  end)
end)

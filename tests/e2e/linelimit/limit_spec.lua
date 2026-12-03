local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local show = function(lines, setup)
  n.exec_lua(setup or [[require("pantry.linelimit").setup()]])
  n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
end

t.describe("linelimit limit", function()
  Helpers.new_child()

  t.it("colorcolumn +1 puts the limit at textwidth", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+1", { win = 0 })
    show({ ("a"):rep(25) })
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("colorcolumn +3 puts the limit two columns past textwidth", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+3", { win = 0 })
    show({ ("a"):rep(25) })
    eq(("a"):rep(25) .. " +3", screen.line(1))
  end)

  t.it("colorcolumn 100 puts the limit at 99", function()
    n.api.nvim_set_option_value("colorcolumn", "100", { win = 0 })
    show({ ("a"):rep(105) })
    eq(("a"):rep(25) .. " +6", screen.line(2))
  end)

  t.it("colorcolumn wins over textwidth and uses its first entry", function()
    n.api.nvim_set_option_value("textwidth", 10, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "21,40", { win = 0 })
    show({ ("a"):rep(25) })
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("textwidth wins over editorconfig", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_buf_set_var(0, "editorconfig", { max_line_length = "10" })
    show({ ("a"):rep(25) })
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("editorconfig max_line_length sets the limit", function()
    n.api.nvim_buf_set_var(0, "editorconfig", { max_line_length = "20" })
    show({ ("a"):rep(25) })
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("editorconfig wins over the filetypes option", function()
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.api.nvim_buf_set_var(0, "editorconfig", { max_line_length = "20" })
    show({ ("a"):rep(25) }, [[require("pantry.linelimit").setup({ filetypes = { lua = 10 } })]])
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("the filetypes option sets the limit for a filetype", function()
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    show({ ("a"):rep(25) }, [[require("pantry.linelimit").setup({ filetypes = { lua = 20 } })]])
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("a window with no limit shows nothing", function()
    n.api.nvim_buf_set_var(0, "editorconfig", { max_line_length = "off" })
    show({ ("a"):rep(15), ("a"):rep(25) })
    eq(("a"):rep(15), screen.line(1))
    eq(("a"):rep(25), screen.line(2))
  end)
end)

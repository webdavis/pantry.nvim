local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local long = ("a"):rep(25)

local show = function(setup)
  n.exec_lua(setup or [[require("pantry.linelimit").setup()]])
  n.api.nvim_buf_set_lines(0, 0, -1, false, { long })
  return screen.line(1)
end

t.describe("linelimit limit", function()
  Helpers.new_child()

  t.it("reads the limit from colorcolumn and textwidth", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+3", { win = 0 })
    eq(long .. " +3", show())
  end)

  t.it("reads the limit from textwidth", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    eq(long .. " +5", show())
  end)

  t.it("reads the limit from editorconfig", function()
    n.api.nvim_buf_set_var(0, "editorconfig", { max_line_length = "20" })
    eq(long .. " +5", show())
  end)

  t.it("reads the limit from the filetypes option", function()
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    eq(long .. " +5", show([[require("pantry.linelimit").setup({ filetypes = { lua = 20 } })]]))
  end)

  t.it("a window with no limit shows nothing", function()
    n.api.nvim_buf_set_var(0, "editorconfig", { max_line_length = "off" })
    eq(long, show())
  end)
end)

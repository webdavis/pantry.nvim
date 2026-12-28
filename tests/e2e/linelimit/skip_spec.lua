local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local long = ("a"):rep(25)

local show = function(setup, buffer_options)
  n.exec_lua(buffer_options or "")
  n.exec_lua(setup or [[require("pantry.linelimit").setup()]])
  n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
  n.api.nvim_buf_set_lines(0, 0, -1, false, { long })
end

t.describe("linelimit skip", function()
  Helpers.new_child()

  t.it("a floating window is skipped", function()
    local ui = Screen.new(40, 6, nil, n.get_session())
    local float_line = ("b"):rep(25)

    show()
    n.exec_lua(([[
    local buf = vim.api.nvim_create_buf(true, false)
    vim.bo[buf].textwidth = 20
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { %q })
    vim.api.nvim_open_win(buf, false, { relative = "editor", row = 4, col = 0, width = 40, height = 1 })
  ]]):format(float_line))

    ui:expect({ attr_ids = {}, any = { long .. " %+5%s*|", float_line .. "%s*|" } })
  end)

  t.it("a float that shows a file is marked on every line once the cursor is in it", function()
    show()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { long, long, long })
    local place = { relative = "editor", row = 4, col = 0, width = 40, height = 3 }
    local float = n.api.nvim_open_win(0, false, place)
    local preview = screen.line(6)

    n.api.nvim_set_current_win(float)

    eq({ long, long .. " +5" }, { preview, screen.line(6) })
  end)

  t.it("a buffer with a buftype is skipped", function()
    show(nil, [[vim.bo.buftype = "nofile"]])
    eq(long, screen.line(1))
  end)

  t.it("a filetype in skip is skipped", function()
    show([[require("pantry.linelimit").setup({ skip = { "markdown" } })]], [[vim.bo.filetype = "markdown"]])
    eq(long, screen.line(1))
  end)
end)

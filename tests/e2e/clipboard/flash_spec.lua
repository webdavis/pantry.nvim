local Helpers = require("tests.helpers")
local t = require("test.testutil")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()

t.describe("clipboard flash among other plugins' highlights", function()
  c.new_child()

  t.it("a copy flashes over text that another plugin highlights", function()
    c.setup("{ flash = { timeout = 10000 }, keys = { gl = 'line' } }")
    c.open({ "one two", "three" })
    local screen = c.flash_screen()
    n.exec_lua([[
      vim.api.nvim_set_hl(0, "Other", { bg = 0xabcdef })
      vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), 0, 0, { end_col = 7, hl_group = "Other" })
    ]])

    c.press("gl")

    screen:expect({ any = "{99:%^?one two}" })
  end)
end)

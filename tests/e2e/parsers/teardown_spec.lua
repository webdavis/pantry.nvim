local t = require("test.testutil")
local Helpers = require("tests.helpers")
local p = require("tests.helpers.parsers")
local n = Helpers.n
local eq = t.eq

t.describe("parsers teardown", function()
  Helpers.new_child()

  t.it("disable restores folds saved for a hidden buffer", function()
    p.setup()
    local buf = n.api.nvim_get_current_buf()
    n.api.nvim_set_option_value("foldmethod", "marker", { win = 0, scope = "local" })
    n.api.nvim_set_option_value("filetype", "c", { buf = buf })
    local other = n.api.nvim_create_buf(false, true)
    n.api.nvim_win_set_buf(0, other)

    n.exec_lua("require('pantry.parsers').disable()")
    n.api.nvim_win_set_buf(0, buf)

    eq("marker", n.api.nvim_get_option_value("foldmethod", { win = 0 }))
  end)
end)

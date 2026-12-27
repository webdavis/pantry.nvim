local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local eq = t.eq

t.describe("sticky-context header when the cursor does not move", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.before_each(function()
    header.open_source()
    header.scroll_to(6, 10)
  end)

  t.it("goes away when the filetype has no parser, and comes back with one that has", function()
    n.api.nvim_set_option_value("filetype", "text", { buf = 0 })
    local in_text = header.shows("M.run", 50)
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    local in_lua = header.shows("M.run", 50)

    eq({ false, true }, { in_text, in_lua })
  end)
end)

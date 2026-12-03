local t = require("test.testutil")
local quickfix = require("pantry.search.quickfix")
local eq = t.eq

t.describe("search quickfix", function()
  local groups = {
    { buf = 3, name = "a.lua", lines = { "x", "  foo foo" }, matches = { { row = 1, col = 2, end_col = 5 } } },
    { buf = 7, name = "b.lua", lines = { "foo" }, matches = { { row = 0, col = 0, end_col = 3 } } },
  }

  t.it("every match becomes a quickfix item", function()
    eq({
      { bufnr = 3, lnum = 2, col = 3, end_lnum = 2, end_col = 6, text = "  foo foo" },
      { bufnr = 7, lnum = 1, col = 1, end_lnum = 1, end_col = 4, text = "foo" },
    }, quickfix.items(groups))
  end)
end)

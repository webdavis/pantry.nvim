local t = require("test.testutil")
local numbers = require("pantry.search.numbers")
local eq = t.eq

t.describe("search numbers", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local view = {
    matches = { at(0, 0), at(2, 4), at(2, 10), at(5, 0) },
    place = { current = 3, before = 2, upto = 3 },
  }

  t.it("each match on a row gets its index right after it, and the current one the total too", function()
    eq({ { col = 7, text = "2" }, { col = 13, text = "3/4" } }, numbers.marks(2, view))
    eq({ { col = 3, text = "4" } }, numbers.marks(5, view))
    eq({}, numbers.marks(3, view))
  end)

  t.it("a number after a match that ends its line is marked for the end of the line", function()
    eq({ { col = 7, text = "2" }, { col = 13, text = "3/4", eol = true } }, numbers.marks(2, view, 13))
    eq({ { col = 7, text = "2" }, { col = 13, text = "3/4" } }, numbers.marks(2, view, 20))
  end)
end)

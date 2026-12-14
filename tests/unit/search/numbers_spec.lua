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

  t.it("each match in the rows on screen gets its index in marks right after it, the current one too", function()
    eq({
      { row = 2, col = 7, text = "‹2›" },
      { row = 2, col = 13, text = "‹3›" },
      { row = 5, col = 3, text = "‹4›" },
    }, numbers.marks(view, 1, 5))
    eq({}, numbers.marks(view, 3, 4))
  end)
end)

local t = require("test.testutil")
local folds = require("pantry.search.folds")
local eq = t.eq

t.describe("search folds", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local found = { at(0, 0), at(2, 4), at(2, 10), at(5, 0), at(9, 0) }

  t.it("a closed fold says how many matches it hides", function()
    eq("3 matches", folds.text(found, 1, 5))
    eq("5 matches", folds.text(found, 0, 9))
  end)

  t.it("a fold that hides one match or none words it so", function()
    eq("1 match", folds.text(found, 4, 6))
    eq(nil, folds.text(found, 6, 8))
  end)
end)

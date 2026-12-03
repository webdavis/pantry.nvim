local t = require("test.testutil")
local labels = require("pantry.search.labels")
local eq = t.eq

t.describe("search labels", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local view = {
    matches = { at(0, 0), at(2, 4), at(2, 10), at(5, 0), at(9, 0) },
    place = { current = 4, before = 3, upto = 4 },
    forward = true,
  }

  t.it("a line with a match gets the hint for its first match", function()
    eq({ { " ↑ 2N", "PantrySearchHint" } }, labels.eol(2, view, {}))
    eq({ { " ↓ 1n", "PantrySearchHint" } }, labels.eol(9, view, {}))
    eq(nil, labels.eol(3, view, {}))
  end)

  t.it("the line of the current match gets the position, two spaces before its hint", function()
    eq({ { " 4/5 · ↑3 ↓1", "PantrySearchPosition" } }, labels.eol(5, view, {}))
    local second = vim.tbl_extend("force", view, { place = { current = 3, before = 2, upto = 3 } })
    eq(
      { { " 3/5 · ↑2 ↓2", "PantrySearchPosition" }, { "  ↑ 1N", "PantrySearchHint" } },
      labels.eol(2, second, {})
    )
  end)

  t.it("hints = false leaves only the position", function()
    eq(nil, labels.eol(9, view, { hints = false }))
    eq({ { " 4/5 · ↑3 ↓1", "PantrySearchPosition" } }, labels.eol(5, view, { hints = false }))
  end)

  t.it("position = false leaves only the hints", function()
    eq(nil, labels.eol(5, view, { position = false }))
    eq({ { " ↓ 1n", "PantrySearchHint" } }, labels.eol(9, view, { position = false }))
  end)

  t.it("before the first match no line gets the position", function()
    local above = vim.tbl_extend("force", view, { place = { current = 0, before = 0, upto = 0 } })
    eq({ { " ↓ 1n", "PantrySearchHint" } }, labels.eol(0, above, {}))
  end)
end)

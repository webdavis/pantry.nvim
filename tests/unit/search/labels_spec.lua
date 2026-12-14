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
    eq({ { " ↑ 2N", "PantrySearchHint" } }, labels.eol(2, view, {}, 80))
    eq({ { " ↓ 1n", "PantrySearchHint" } }, labels.eol(9, view, {}, 80))
    eq(nil, labels.eol(3, view, {}, 80))
  end)

  t.it("the line of the current match ends with the index and the total, two spaces before its hint", function()
    eq({ { " 4/5", "PantrySearchPosition" } }, labels.eol(5, view, {}, 80))
    local second = vim.tbl_extend("force", view, { place = { current = 3, before = 2, upto = 3 } })
    eq({ { " 3/5", "PantrySearchPosition" }, { "  ↑ 1N", "PantrySearchHint" } }, labels.eol(2, second, {}, 80))
  end)

  t.it("hints = false leaves only the position", function()
    eq(nil, labels.eol(9, view, { hints = false }, 80))
    eq({ { " 4/5", "PantrySearchPosition" } }, labels.eol(5, view, { hints = false }, 80))
  end)

  t.it("position = false leaves only the hints", function()
    eq(nil, labels.eol(5, view, { position = false }, 80))
    eq({ { " ↓ 1n", "PantrySearchHint" } }, labels.eol(9, view, { position = false }, 80))
  end)

  t.it("before the first match no line gets the position", function()
    local above = vim.tbl_extend("force", view, { place = { current = 0, before = 0, upto = 0 } })
    eq({ { " ↓ 1n", "PantrySearchHint" } }, labels.eol(0, above, {}, 80))
  end)

  t.it("the count is left out when the cells after the text cannot hold it", function()
    eq({ { " 4/5", "PantrySearchPosition" } }, labels.eol(5, view, { hints = false }, 4))
    eq(nil, labels.eol(5, view, { hints = false }, 3))
  end)

  t.it("the room after a wrapped line is what its last screen row leaves past the end of line cell", function()
    eq(79, labels.room(0, 80, true, 0))
    eq(69, labels.room(10, 80, true, 0))
    eq(-1, labels.room(80, 80, true, 0))
    eq(74, labels.room(85, 80, true, 0))
  end)

  t.it("the room after an unwrapped line counts from the first column on screen", function()
    eq(69, labels.room(10, 80, false, 0))
    eq(74, labels.room(85, 80, false, 80))
    eq(79, labels.room(10, 80, false, 20))
  end)

  t.it("past the rows a stopped count read, no line gets the position", function()
    local beyond = vim.tbl_extend("force", view, { partial = true, beyond = true, cursor_row = 7 })
    eq(nil, labels.eol(5, beyond, { hints = false }, 80))
  end)

  t.it("past the rows a stopped count read, the cursor line ends with the count as at least", function()
    local beyond = vim.tbl_extend("force", view, { partial = true, beyond = true, cursor_row = 7 })
    eq({ { " >5/>5", "PantrySearchPosition" } }, labels.eol(7, beyond, { hints = false }, 80))
  end)
end)

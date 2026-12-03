local t = require("test.testutil")
local strip = require("pantry.search.strip")
local eq = t.eq

t.describe("search strip", function()
  local at = function(row)
    return { row = row, col = 0, end_col = 3 }
  end

  local letters = { track = ".", thumb = "#", match = "-", current = "=" }

  local drawn = function(cells)
    return table.concat(vim.tbl_map(function(cell)
      return letters[cell]
    end, cells))
  end

  t.it("a row of the strip holds a tick when the lines it covers hold a match, and is track when not", function()
    eq({ "thumb", "match", "track", "match" }, strip.cells(40, 0, 9, { at(15), at(16), at(39) }, nil, 4))
    eq("#..-.....-", drawn(strip.cells(100, 0, 9, { at(35), at(36), at(99) }, nil, 10)))
  end)

  t.it("the row that holds the current match gets a tick of its own", function()
    eq("#..=.....-", drawn(strip.cells(100, 0, 9, { at(35), at(36), at(99) }, at(36), 10)))
  end)

  t.it("the thumb covers the rows that stand for the lines on screen, under the ticks", function()
    eq("..##......", drawn(strip.cells(100, 20, 39, {}, nil, 10)))
    eq("..###.....", drawn(strip.cells(100, 25, 44, {}, nil, 10)))
    eq("..#=.....-", drawn(strip.cells(100, 20, 39, { at(35), at(99) }, at(35), 10)))
  end)

  t.it("a file shorter than the window gets a row for each line and leaves the rest as track", function()
    eq("#-#.......", drawn(strip.cells(3, 0, 2, { at(1) }, nil, 10)))
    eq("##=.......", drawn(strip.cells(3, 0, 2, { at(2) }, at(2), 10)))
    eq("#...", drawn(strip.cells(1, 0, 0, {}, nil, 4)))
  end)

  t.it("the thumb follows the lines on screen, however many rows wrapping and folds make them fill", function()
    eq("....#.....", drawn(strip.cells(100, 40, 42, {}, nil, 10)))
    eq("##########", drawn(strip.cells(100, 0, 99, {}, nil, 10)))
  end)

  t.it("the strip is visible only in a window with room", function()
    eq(true, strip.visible(80, 10, {}))
    eq(false, strip.visible(79, 10, {}))
    eq(false, strip.visible(80, 9, {}))
    eq(true, strip.visible(60, 8, { min_width = 60, min_height = 8 }))
    eq(false, strip.visible(59, 8, { min_width = 60 }))
    eq(false, strip.visible(200, 50, false))
  end)
end)

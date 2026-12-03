local t = require("test.testutil")
local wrap = require("pantry.search.wrap")
local eq = t.eq

t.describe("search wrap", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local found = { at(1, 0), at(4, 2), at(8, 0) }

  t.it("a jump from the last match to the first wrapped to the top", function()
    eq("top", wrap.direction(found, { row = 8, col = 0 }, { row = 1, col = 0 }, "down"))
    eq("top", wrap.direction(found, { row = 9, col = 5 }, { row = 1, col = 0 }, "down"))
    eq(nil, wrap.direction(found, { row = 1, col = 0 }, { row = 4, col = 2 }, "down"))
    eq(nil, wrap.direction(found, { row = 4, col = 2 }, { row = 1, col = 0 }, "down"))
    eq(nil, wrap.direction(found, { row = 8, col = 0 }, { row = 0, col = 0 }, "down"))
  end)

  t.it("a jump from the first match to the last wrapped to the bottom", function()
    eq("bottom", wrap.direction(found, { row = 1, col = 0 }, { row = 8, col = 0 }, "up"))
    eq("bottom", wrap.direction(found, { row = 0, col = 0 }, { row = 8, col = 0 }, "up"))
    eq(nil, wrap.direction(found, { row = 4, col = 2 }, { row = 8, col = 0 }, "up"))
  end)

  t.it("a cursor that stays on the only match did not wrap", function()
    eq(nil, wrap.direction({ at(1, 0) }, { row = 1, col = 0 }, { row = 1, col = 0 }, "down"))
  end)

  t.it("a jump is a wrap only against the way the search travels", function()
    local two = { at(1, 0), at(8, 0) }
    eq(nil, wrap.direction(two, { row = 1, col = 0 }, { row = 8, col = 0 }, "down"))
    eq("bottom", wrap.direction(two, { row = 1, col = 0 }, { row = 8, col = 0 }, "up"))
    eq(nil, wrap.direction(two, { row = 8, col = 0 }, { row = 1, col = 0 }, "up"))
    eq("top", wrap.direction(two, { row = 8, col = 0 }, { row = 1, col = 0 }, "down"))
    eq(nil, wrap.direction(two, { row = 8, col = 0 }, { row = 1, col = 0 }, nil))
  end)

  t.it("the last key tells which way a search travels", function()
    eq({ "down", "up" }, { wrap.travel("n", true), wrap.travel("N", true) })
    eq({ "up", "down" }, { wrap.travel("n", false), wrap.travel("N", false) })
    eq({ "down", "up" }, { wrap.travel("*", false), wrap.travel("#", true) })
    eq({ "down", "up" }, { wrap.travel("\r", true), wrap.travel("\r", false) })
    eq(nil, wrap.travel("G", true))
  end)
end)

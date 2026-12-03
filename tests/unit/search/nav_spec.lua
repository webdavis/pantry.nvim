local t = require("test.testutil")
local nav = require("pantry.search.nav")
local eq = t.eq

t.describe("search nav", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local found = { at(0, 0), at(2, 4), at(2, 10), at(5, 0) }

  t.it("a step forward lands on the next match after the cursor", function()
    eq(2, nav.target(found, { row = 0, col = 0 }, 1, true))
    eq(3, nav.target(found, { row = 2, col = 5 }, 1, true))
    eq(3, nav.target(found, { row = 1, col = 0 }, 2, true))
  end)

  t.it("a step back lands on the match before the cursor", function()
    eq(3, nav.target(found, { row = 5, col = 0 }, -1, true))
    eq(2, nav.target(found, { row = 2, col = 5 }, -1, true))
    eq(2, nav.target(found, { row = 4, col = 0 }, -2, true))
  end)

  t.it("a step past either end wraps around when 'wrapscan' is on", function()
    eq({ 1, "top" }, { nav.target(found, { row = 5, col = 0 }, 1, true) })
    eq({ 4, "bottom" }, { nav.target(found, { row = 0, col = 0 }, -1, true) })
    eq({}, { nav.target(found, { row = 5, col = 0 }, 1, false) })
    eq({}, { nav.target(found, { row = 0, col = 0 }, -1, false) })
    eq({}, { nav.target({}, { row = 0, col = 0 }, 1, true) })
  end)

  t.it("a count picks that match, held between the first and the last", function()
    eq(3, nav.pick(found, 3))
    eq(4, nav.pick(found, 99))
    eq(1, nav.pick(found, 0))
    eq(nil, nav.pick({}, 1))
  end)
end)

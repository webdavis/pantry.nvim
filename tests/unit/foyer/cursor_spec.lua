local t = require("test.testutil")
local eq = t.eq

t.describe("foyer cursor", function()
  local snap = function(from, to)
    return require("pantry.foyer.cursor").snap({ 5, 6, 10, 14 }, from, to)
  end

  t.it("a move lands on the next row in its direction, and stops at the first and the last", function()
    eq({
      6,
      10,
      6,
      5,
      14,
      5,
      10,
    }, { snap(5, 6), snap(6, 7), snap(10, 9), snap(10, 1), snap(14, 20), snap(5, 2), snap(10, 10) })
  end)

  t.it(
    "the view starts at the first line whenever the row fits with it, and else scrolls only as far as it needs",
    function()
      local topline = require("pantry.foyer.cursor").topline

      eq({ 1, 1, 3 }, { topline(4, 10), topline(10, 10), topline(12, 10) })
    end
  )

  t.it("the nearest row is the closest line, and the one below on a tie", function()
    local nearest = require("pantry.foyer.cursor").nearest

    eq(
      { 5, 10, 14, 10 },
      { nearest({ 5, 10, 14 }, 4), nearest({ 5, 10, 14 }, 9), nearest({ 5, 10, 14 }, 20), nearest({ 6, 10 }, 8) }
    )
  end)
end)

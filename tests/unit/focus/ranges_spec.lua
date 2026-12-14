local t = require("test.testutil")
local ranges = require("pantry.focus.core.ranges")

local make_sut = function(chain, start)
  return function(level, delta)
    return ranges.select(chain, start, level, delta)
  end
end

t.describe("focus ranges", function()
  t.it("lights the default level before a level is chosen", function()
    local select = make_sut({ { first = 3, last = 3 }, { first = 2, last = 4 }, { first = 0, last = 8 } }, 2)

    local range = select()

    t.eq({ first = 2, last = 4 }, range)
  end)

  t.it("keeps the chosen level when the cursor moves to a different chain", function()
    local select = make_sut({ { first = 6, last = 6 }, { first = 5, last = 7 }, { first = 0, last = 8 } }, 2)

    local range = select(1)

    t.eq({ first = 6, last = 6 }, range)
  end)

  t.it("clamps a remembered level when the new chain is shorter", function()
    local select = make_sut({ { first = 5, last = 5 }, { first = 0, last = 8 } }, 2)

    local range, level = select(4)

    t.eq({ first = 0, last = 8 }, range)
    t.eq(2, level)
  end)

  t.it("widens to the next enclosing block", function()
    local select = make_sut({
      { first = 3, last = 3 },
      { first = 2, last = 4 },
      { first = 1, last = 5 },
      { first = 0, last = 8 },
    }, 2)

    local range = select(nil, 1)

    t.eq({ first = 1, last = 5 }, range)
  end)

  t.it("narrows from the enclosing block to the cursor line", function()
    local select = make_sut({ { first = 3, last = 3 }, { first = 2, last = 4 }, { first = 0, last = 8 } }, 2)

    local range = select(2, -1)

    t.eq({ first = 3, last = 3 }, range)
  end)

  t.it("narrows from the widest available level after the chain shrinks", function()
    local select = make_sut({ { first = 3, last = 3 }, { first = 0, last = 8 } }, 2)

    local range = select(4, -1)

    t.eq({ first = 3, last = 3 }, range)
  end)

  t.it("does not widen past the whole buffer", function()
    local select = make_sut({ { first = 3, last = 3 }, { first = 0, last = 8 } }, 1)

    local range = select(2, 1)

    t.eq({ first = 0, last = 8 }, range)
  end)

  t.it("does not narrow past the cursor line", function()
    local select = make_sut({ { first = 3, last = 3 }, { first = 0, last = 8 } }, 2)

    local range = select(1, -1)

    t.eq({ first = 3, last = 3 }, range)
  end)

  t.it("reports no change when the same rows in the same buffer stay lit", function()
    local before, after = { buf = 1, first = 2, last = 4 }, { buf = 1, first = 2, last = 4 }

    local changed = ranges.changed(before, after)

    t.eq(false, changed)
  end)

  t.it("reports a change when the buffer changes even if the same row numbers stay lit", function()
    local before, after = { buf = 1, first = 2, last = 4 }, { buf = 2, first = 2, last = 4 }

    local changed = ranges.changed(before, after)

    t.eq(true, changed)
  end)

  t.it("dims visible rows outside the lit range without dimming its endpoints", function()
    local lit = { first = 3, last = 5 }

    local above_last, below_first = ranges.dim_bounds(lit, 1, 7)

    t.eq({ 2, 6 }, { above_last, below_first })
  end)

  t.it("dims only the visible rows when the lit range is off screen", function()
    local lit = { first = 8, last = 10 }
    local top, bottom = 1, 5

    local above_last, below_first = ranges.dim_bounds(lit, top, bottom)

    t.eq(bottom, above_last)
    t.eq(true, below_first > bottom)
  end)
end)

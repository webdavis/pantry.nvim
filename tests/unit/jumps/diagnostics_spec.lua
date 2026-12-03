local t = require("test.testutil")
local diagnostics = require("pantry.jumps.core.diagnostics")

local at = function(row, col, last_col)
  return { row = row, col = col, last_col = last_col or 20, diagnostic = {} }
end

t.describe("jumps diagnostic targets", function()
  t.it("counts diagnostics on the same row in column order", function()
    local first, second, third = at(2, 4), at(2, 7), at(3, 0)

    local target = diagnostics.target({ third, second, first }, { 2, 0 }, 1, 2, 4, true)

    t.eq(second, target)
  end)

  t.it("chooses the rightmost earlier column when going backwards", function()
    local first, second, third = at(2, 0), at(2, 2), at(2, 4)

    local target = diagnostics.target({ second, third, first }, { 2, 4 }, -1, 1, 4, true)

    t.eq(second, target)
  end)

  t.it("wraps from the last row to the earliest matching diagnostic", function()
    local first, second, third = at(1, 2), at(3, 0), at(4, 0)

    local target = diagnostics.target({ second, first, third }, { 4, 0 }, 1, 1, 4, true)

    t.eq(first, target)
  end)

  t.it("wraps backwards to the last matching diagnostic", function()
    local first, last = at(2, 0), at(4, 0)

    local target = diagnostics.target({ first, last }, { 1, 0 }, -1, 1, 4, true)

    t.eq(last, target)
  end)

  t.it("stops at the last diagnostic when wrapping is disabled", function()
    local first, last = at(2, 0), at(4, 0)

    local target = diagnostics.target({ first, last }, { 1, 0 }, 1, 3, 4, false)

    t.eq(last, target)
  end)

  t.it("skips an out-of-line column already clamped to the cursor", function()
    local at_eol, next_line = at(2, 12, 9), at(3, 0)

    local target = diagnostics.target({ at_eol, next_line }, { 2, 9 }, 1, 1, 4, false)

    t.eq(next_line, target)
  end)

  t.it("stays put without a matching diagnostic", function()
    local diagnostics_after = { at(3, 0) }

    local target = diagnostics.target(diagnostics_after, { 2, 0 }, -1, 1, 4, false)

    t.eq(nil, target)
  end)
end)

local t = require("test.testutil")
local rows = require("pantry.rows")

t.describe("markdown navigation target", function()
  t.it("finds the nearest checkbox on a later row regardless of input order", function()
    local candidates = { 9, 2, 5, 4 }

    local target = rows.step(candidates, 4, 1, 1)

    t.eq(5, target)
  end)

  t.it("goes back to the opening fence when inside a code block", function()
    local fences = { 2, 6 }

    local target = rows.step(fences, 8, -1, 1)

    t.eq(6, target)
  end)

  t.it("skips the current opening fence when going backward", function()
    local fences = { 2, 6 }

    local target = rows.step(fences, 6, -1, 1)

    t.eq(2, target)
  end)

  t.it("counts each row only once", function()
    local candidates = { 3, 3, 6, 9 }

    local target = rows.step(candidates, 1, 1, 2)

    t.eq(6, target)
  end)

  t.it("stops at the last fence when the count exceeds the remaining targets", function()
    local fences = { 3, 8, 11 }

    local target = rows.step(fences, 4, 1, 5)

    t.eq(11, target)
  end)

  t.it("does not wrap when there is no checkbox ahead", function()
    local candidates = { 2, 5 }

    local target = rows.step(candidates, 5, 1, 1)

    t.eq(nil, target)
  end)

  t.it("does not move when there are no targets", function()
    local candidates = {}

    local target = rows.step(candidates, 1, 1, 1)

    t.eq(nil, target)
  end)
end)

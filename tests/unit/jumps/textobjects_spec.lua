local t = require("test.testutil")
local textobjects = require("pantry.jumps.core.textobjects")

t.describe("jumps textobject targets", function()
  t.it("chooses the next start at a later column on the same line", function()
    local ranges = { { { 1, 6, 16, 1, 9, 19 }, { 1, 2, 12, 1, 5, 15 } }, { { 1, 0, 10, 2, 0, 20 } } }
    local from = { 2, 2 }

    local row, col = textobjects.target(ranges, from, 1, true)

    t.eq({ 2, 6 }, { row, col })
  end)

  t.it("chooses the nearest previous inclusive end across capture groups", function()
    local ranges = { { { 1, 0, 10, 2, 5, 25 } }, { { 2, 2, 22, 2, 7, 27 } } }
    local from = { 3, 9 }

    local row, col = textobjects.target(ranges, from, -1, false)

    t.eq({ 3, 6 }, { row, col })
  end)

  t.it("can choose the end over a later start when either edge is allowed", function()
    local ranges = { { { 0, 0, 0, 2, 7, 27 }, { 3, 0, 30, 4, 1, 41 } } }
    local from = { 2, 0 }

    local row, col = textobjects.target(ranges, from, 1)

    t.eq({ 3, 6 }, { row, col })
  end)

  t.it("ends on the preceding line when a capture ends at column zero", function()
    local ranges = { { { 0, 0, 0, 3, 0, 30 } } }
    local from = { 1, 0 }

    local row, col = textobjects.target(ranges, from, 1, false)

    t.eq({ 3 }, { row, col })
  end)

  t.it("does not pick an edge at the cursor", function()
    local ranges = { { { 1, 2, 12, 1, 6, 16 } } }
    local from = { 2, 2 }

    local row = textobjects.target(ranges, from, 1, true)

    t.eq(nil, row)
  end)
end)

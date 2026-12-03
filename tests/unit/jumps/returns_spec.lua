local t = require("test.testutil")
local rows = require("pantry.rows")

t.describe("jumps return targets", function()
  t.it("counts distinct return rows after the cursor", function()
    local capture_rows = { 3, 5, 5, 8 }

    local target = rows.step(capture_rows, 3, 1, 2)

    t.eq(8, target)
  end)

  t.it("finds the nearest preceding return regardless of capture order", function()
    local capture_rows = { 5, 3, 8 }

    local target = rows.step(capture_rows, 8, -1, 1)

    t.eq(5, target)
  end)
end)

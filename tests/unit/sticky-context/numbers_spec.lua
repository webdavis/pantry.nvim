local t = require("test.testutil")
local numbers = require("pantry.sticky-context.present.numbers")

t.describe("sticky-context numbers", function()
  t.it("numbers each pinned line by its distance from the cursor", function()
    local pinned = { { line = 3 }, { line = 10 } }

    local labels = numbers.of_pinned(pinned, 12)

    t.eq({ "9", "2" }, labels)
  end)
end)

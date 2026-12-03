local t = require("test.testutil")
local numbers = require("pantry.sticky-context.present.numbers")

t.describe("sticky-context numbers", function()
  t.it("numbers each pinned line by its distance from the cursor", function()
    local pinned = { { distance = 9 }, { distance = 2 } }

    local labels = numbers.of_pinned(pinned)

    t.eq({ "9", "2" }, labels)
  end)

  t.it("labels the teeth row with the count of hidden scopes", function()
    t.eq("+4", numbers.of_hidden(4))
  end)

  t.it("leaves the teeth row unlabelled when nothing is hidden", function()
    t.eq("", numbers.of_hidden(0))
  end)
end)

local t = require("test.testutil")
local placing = require("tests.helpers.sticky_layers")("present.placing")

t.describe("sticky-context fact placing", function()
  t.it("puts the facts beside the line while they fit", function()
    local facts = { { columns = 8 }, { columns = 8 } }

    local placed = placing.place(facts, 20)

    t.eq(facts, placed)
  end)

  t.it("stops at the first fact that does not fit", function()
    local facts = { { columns = 8 }, { columns = 9 }, { columns = 1 } }

    local placed = placing.place(facts, 19)

    t.eq({ facts[1] }, placed)
  end)
end)

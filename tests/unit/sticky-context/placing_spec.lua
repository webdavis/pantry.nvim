local t = require("test.testutil")
local placing = require("tests.helpers.sticky_layers")("present.placing")

t.describe("sticky-context fact placing", function()
  t.it("puts the facts beside the line while they fit", function()
    local words = { "2 errors", "18 lines" }

    local placed = placing.place(words, { beside = 30, below = 0 })

    t.eq({ beside = { "2 errors", "18 lines" }, below = {} }, placed)
  end)
end)

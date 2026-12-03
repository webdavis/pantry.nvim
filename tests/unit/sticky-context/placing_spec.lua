local t = require("test.testutil")
local placing = require("tests.helpers.sticky_layers")("present.placing")

t.describe("sticky-context fact placing", function()
  t.it("puts the facts beside the line while they fit", function()
    local words = { "2 errors", "18 lines" }

    local placed = placing.place(words, { beside = 30, below = 0 })

    t.eq({ beside = { "2 errors", "18 lines" }, below = {} }, placed)
  end)

  t.it("moves the facts that do not fit beside the line to the row below", function()
    local words = { "2 errors", "18 lines", "↑ setup" }

    local placed = placing.place(words, { beside = 12, below = 40 })

    t.eq({ beside = { "2 errors" }, below = { "18 lines", "↑ setup" } }, placed)
  end)

  t.it("counts a character such as ↑ as one column", function()
    local words = { "↑ setup" }

    local placed = placing.place(words, { beside = 9, below = 0 })

    t.eq({ beside = { "↑ setup" }, below = {} }, placed)
  end)
end)

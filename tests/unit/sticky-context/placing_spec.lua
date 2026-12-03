local t = require("test.testutil")
local placing = require("tests.helpers.sticky_layers")("present.placing")

t.describe("sticky-context fact placing", function()
  t.it("puts the facts beside the line while they fit", function()
    local facts = { { text = "2 errors", trouble = "error" }, { text = "18 lines" } }

    local placed = placing.place(facts, { beside = 30, below = 30, height = 3, free_rows = 1 })

    t.eq({ beside = facts, below = {} }, placed)
  end)

  t.it("moves the facts that do not fit beside the line to the row below", function()
    local facts = { { text = "2 errors", trouble = "error" }, { text = "18 lines" }, { text = "↑ setup" } }

    local placed = placing.place(facts, { beside = 12, below = 40, height = 1, free_rows = 1 })

    t.eq({ beside = { facts[1] }, below = { facts[2], facts[3] } }, placed)
  end)

  t.it("counts a character such as ↑ as one column", function()
    local facts = { { text = "↑ setup" } }

    local placed = placing.place(facts, { beside = 9, below = 9, height = 1, free_rows = 0 })

    t.eq({ beside = facts, below = {} }, placed)
  end)

  t.it("places the first fact below when it exactly fills that row", function()
    local fact = { text = "18 lines" }

    local placed = placing.place({ fact }, { beside = 0, below = 8, height = 1, free_rows = 1 })

    t.eq({ beside = {}, below = { fact } }, placed)
  end)
end)

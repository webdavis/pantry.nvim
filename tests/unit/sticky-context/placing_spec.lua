local t = require("test.testutil")
local placing = require("tests.helpers.sticky_layers")("present.placing")

t.describe("sticky-context fact placing", function()
  t.it("puts the facts beside the line while they fit", function()
    local facts = { { text = "2 errors", columns = 8, trouble = "error" }, { text = "18 lines", columns = 8 } }

    local placed = placing.place(facts, { beside = 30, below = 30, height = 3, free_rows = 1 })

    t.eq({ beside = facts, below = {} }, placed)
  end)

  t.it("moves the facts that do not fit beside the line to the row below", function()
    local facts = {
      { text = "2 errors", columns = 8, trouble = "error" },
      { text = "18 lines", columns = 8 },
      { text = "↑ setup", columns = 7 },
    }

    local placed = placing.place(facts, { beside = 12, below = 40, height = 1, free_rows = 1 })

    t.eq({ beside = { facts[1] }, below = { facts[2], facts[3] } }, placed)
  end)

  t.it("does not use the row below when it would cover the cursor", function()
    local fact = { text = "↑ setup", columns = 7 }

    local placed = placing.place({ fact }, { beside = 0, below = 9, height = 1, free_rows = 0 })

    t.eq({ beside = {}, below = {} }, placed)
  end)

  t.it("places the first fact below when it exactly fills that row", function()
    local fact = { text = "18 lines", columns = 8 }

    local placed = placing.place({ fact }, { beside = 0, below = 8, height = 1, free_rows = 1 })

    t.eq({ beside = {}, below = { fact } }, placed)
  end)

  t.it("moves a wide label below instead of clipping it beside the line", function()
    local fact = { text = "↑ 東京", columns = 6 }

    local placed = placing.place({ fact }, { beside = 7, below = 6, height = 1, free_rows = 1 })

    t.eq({ beside = {}, below = { fact } }, placed)
  end)
end)

local t = require("test.testutil")
local layout = require("pantry.ansible.core.layout")
local eq = t.eq

t.describe("ansible run view layout", function()
  t.it("an 80 by 24 editor gets a 76 by 20 view", function()
    local placed = layout.place({ columns = 80, lines = 24 })

    eq({
      head = { row = 1, col = 2, width = 76, height = 3 },
      output = { row = 4, col = 2, width = 76, height = 16 },
      legend = { row = 20, col = 2, width = 76, height = 1 },
    }, placed)
  end)

  t.it("a 43 by 14 editor gets every column and twelve rows", function()
    local placed = layout.place({ columns = 43, lines = 14 })

    eq({
      head = { row = 0, col = 0, width = 43, height = 3 },
      output = { row = 3, col = 0, width = 43, height = 8 },
      legend = { row = 11, col = 0, width = 43, height = 1 },
    }, placed)
  end)

  t.it("a big editor caps the view at 88 by 22, in the middle", function()
    local placed = layout.place({ columns = 200, lines = 60 })

    eq({ row = 18, col = 56, width = 88, height = 3 }, placed.head)
    eq(22, placed.head.height + placed.output.height + placed.legend.height)
  end)
end)

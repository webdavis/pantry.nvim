local t = require("test.testutil")
local layout = require("pantry.ansible.core.layout")
local eq = t.eq

local SHARE = { width = 0.9, height = 0.8 }

t.describe("ansible run view layout", function()
  t.it("a 160 by 45 editor gets a 144 by 36 frame, the output on the left and a 32-column list on the right", function()
    local placed = layout.view({ columns = 160, lines = 45 }, SHARE)

    eq({
      frame = { row = 3, col = 8, width = 144, height = 36 },
      side = true,
      head = { row = 4, col = 10, width = 107, height = 2 },
      output = { row = 7, col = 10, width = 107, height = 31 },
      list = { row = 4, col = 118, width = 32, height = 34 },
    }, placed)
  end)

  t.it("an 80 by 24 editor gets every column, 20 rows and a 24-column list", function()
    local placed = layout.view({ columns = 80, lines = 24 }, SHARE)

    eq({
      frame = { row = 1, col = 0, width = 80, height = 20 },
      side = true,
      head = { row = 2, col = 2, width = 51, height = 2 },
      output = { row = 5, col = 2, width = 51, height = 15 },
      list = { row = 2, col = 54, width = 24, height = 18 },
    }, placed)
  end)

  t.it("under 70 inner columns the list folds into the output's place", function()
    local placed = layout.view({ columns = 43, lines = 30 }, SHARE)

    eq({
      frame = { row = 2, col = 0, width = 43, height = 24 },
      side = false,
      head = { row = 3, col = 2, width = 39, height = 2 },
      output = { row = 6, col = 2, width = 39, height = 19 },
      list = { row = 6, col = 2, width = 39, height = 19 },
    }, placed)
    eq({ false, true }, {
      layout.view({ columns = 71, lines = 30 }, SHARE).side,
      layout.view({ columns = 72, lines = 30 }, SHARE).side,
    })
  end)

  t.it("the panes and the separator fill the frame's inner width exactly", function()
    for _, columns in ipairs({ 72, 100, 120, 200, 317 }) do
      local placed = layout.view({ columns = columns, lines = 40 }, SHARE)

      eq(placed.frame.width - 2, placed.output.width + 2 + 1 + placed.list.width)
      eq(placed.frame.col + placed.frame.width - 1, placed.list.col + 1 + placed.list.width)
    end
  end)

  t.it("a card sizes to its content, keeps its top row while it fits, and stays inside the editor", function()
    local editor = { columns = 160, lines = 45 }

    eq({ row = 6, col = 59, width = 40, height = 5 }, layout.card(editor, 40, 5))
    eq({ row = 6, col = 59, width = 40, height = 12 }, layout.card(editor, 40, 12))
    eq({ row = 0, col = 29, width = 100, height = 41 }, layout.card(editor, 300, 300))
    eq({ row = 0, col = 0, width = 41, height = 20 }, layout.card({ columns = 43, lines = 24 }, 60, 40))
  end)
end)

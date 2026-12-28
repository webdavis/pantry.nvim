local t = require("test.testutil")
local Covered = require("pantry.sticky-context.read.covered")

local FLOAT, POP_UP = 1, 2

-- Says whether `pop_up` covers the top two rows of a float at row 10, column 10, 20 by 10 cells.
local is_covered = function(pop_up, current)
  local place = { relative = "editor", zindex = 50, width = 5, height = 2 }
  local places = {
    [FLOAT] = vim.tbl_extend("force", place, { row = 10, col = 10, width = 20, height = 10 }),
    [POP_UP] = vim.tbl_extend("force", place, pop_up),
  }
  return Covered.new({
    windows = function()
      return { FLOAT, POP_UP }
    end,
    get_current_win = function()
      return current or POP_UP
    end,
    win_get_config = function(win)
      return places[win]
    end,
    win_get_position = function(win)
      return { places[win].row, places[win].col }
    end,
  })(FLOAT, 2)
end

t.describe("sticky-context header and a pop-up over it", function()
  t.it("is covered by a pop-up over its rows, not by one beside, above or below them", function()
    local over = is_covered({ row = 11, col = 12 })
    local left = is_covered({ row = 11, col = 5 })
    local right = is_covered({ row = 11, col = 30 })
    local above = is_covered({ row = 8, col = 12 })
    local below = is_covered({ row = 12, col = 12 })

    t.eq({ true, false, false, false, false }, { over, left, right, above, below })
  end)

  t.it("counts the border of the pop-up", function()
    t.eq(true, is_covered({ row = 7, col = 12, border = { "+" } }))
  end)

  t.it("is not covered by a hidden pop-up, or by one at another level", function()
    local hidden = is_covered({ row = 11, col = 12, hide = true })
    local higher = is_covered({ row = 11, col = 12, zindex = 51 })

    t.eq({ false, false }, { hidden, higher })
  end)

  t.it("is not covered while the cursor is in its own float", function()
    t.eq(false, is_covered({ row = 11, col = 12 }, FLOAT))
  end)
end)

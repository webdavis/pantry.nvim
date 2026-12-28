local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local eq = t.eq

t.describe("sticky-context header in a short window", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  local header_height = function()
    n.command("redraw")
    n.exec_lua("vim.wait(5)")
    return n.exec_lua([[
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          return vim.api.nvim_win_get_height(win)
        end
      end
      return 0
    ]])
  end

  local shorten = function(height)
    n.command("belowright new")
    n.command("wincmd k")
    n.api.nvim_win_set_height(0, height)
  end

  t.it("does not grow and shrink on every line of wrapped text", function()
    header.open_source()
    local wrapped = "      item:go('" .. ("long "):rep(18) .. "')"
    for _ = 1, 15 do
      n.api.nvim_buf_set_lines(0, 5, 5, false, { wrapped, "      item:rest()", "      item:stop()" })
    end
    shorten(5)
    header.scroll_to(6, 9)

    local heights = {}
    for line = 1, 30 do
      n.feed("j")
      heights[line] = header_height()
    end

    local changes = 0
    for line = 2, 30 do
      changes = changes + (heights[line] == heights[line - 1] and 0 or 1)
    end
    eq({ true, 0 }, { heights[30] > 0, changes }, table.concat(heights, " "))
  end)

  t.it("leaves out the row of facts", function()
    header.open_source()
    header.scroll_to(6, 12)
    local in_tall = header.shows("run: 11 lines", 500)

    shorten(7)
    header.scroll_to(6, 12)
    local in_short = { header.shows("M.run", 500), header.shows("run: 11 lines", 50) }

    eq({ true, { true, false } }, { in_tall, in_short })
  end)
end)

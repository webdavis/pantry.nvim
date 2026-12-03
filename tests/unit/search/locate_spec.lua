local t = require("test.testutil")
local locate = require("pantry.search.locate")
local eq = t.eq

t.describe("search locate", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local found = { at(0, 0), at(2, 4), at(2, 10), at(5, 0) }

  t.it("the match under the cursor is the current one", function()
    eq({ current = 2, before = 1, upto = 2 }, locate(found, { row = 2, col = 4 }))
    eq({ current = 2, before = 2, upto = 2 }, locate(found, { row = 2, col = 6 }))
  end)

  t.it("while a search is typed, a cursor at the end of a match counts as on its start", function()
    eq({ current = 2, before = 1, upto = 2 }, locate(found, { row = 2, col = 7 }, true))
    eq({ current = 2, before = 2, upto = 2 }, locate(found, { row = 2, col = 8 }, true))
    eq({ current = 2, before = 2, upto = 2 }, locate(found, { row = 2, col = 7 }))
  end)

  t.it("off a match, the current index is the one Neovim's own count gives", function()
    local lines = { "x", "foo", "x x", "foo foo x", "x" }
    local buf = vim.api.nvim_create_buf(false, true)
    local before = vim.api.nvim_get_current_buf()
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.fn.setreg("/", "foo")
    t.finally(function()
      vim.api.nvim_set_current_buf(before)
      vim.fn.setreg("/", "")
    end)
    local scanned = require("pantry.search.matches").scan(buf, "foo")
    for row, line in ipairs(lines) do
      for col = 0, #line - 1 do
        vim.api.nvim_win_set_cursor(0, { row, col })
        local ours = locate(scanned, { row = row - 1, col = col }).current
        eq({ row, col, vim.fn.searchcount().current }, { row, col, ours })
      end
    end
  end)

  t.it("a buffer with no match has no current match", function()
    eq(nil, locate({}, { row = 0, col = 0 }))
  end)
end)

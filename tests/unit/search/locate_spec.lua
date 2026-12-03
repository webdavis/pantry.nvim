local t = require("test.testutil")
local locate = require("pantry.search.locate")
local Helpers = require("tests.helpers.search")
local eq = t.eq

t.describe("search locate", function()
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
    local buf = Helpers.buffer(lines)
    Helpers.keep_search()
    vim.api.nvim_buf_call(buf, function()
      vim.fn.setreg("/", "foo")
      local scanned = require("pantry.search.matches").scan(buf, "foo")
      for row, line in ipairs(lines) do
        for col = 0, #line - 1 do
          vim.api.nvim_win_set_cursor(0, { row, col })
          local ours = locate(scanned, { row = row - 1, col = col }).current
          eq({ row, col, vim.fn.searchcount().current }, { row, col, ours })
        end
      end
    end)
  end)

  t.it("a buffer with no match has no current match", function()
    eq(nil, locate({}, { row = 0, col = 0 }))
  end)
end)

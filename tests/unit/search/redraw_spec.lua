local t = require("test.testutil")
local redraw = require("pantry.search.redraw")
local eq = t.eq

t.describe("search redraw", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  local found =
    { { row = 2, col = 0, end_col = 3 }, { row = 30, col = 0, end_col = 3 }, { row = 34, col = 0, end_col = 3 } }
  local plain = { hints = false, badge = false }

  local shown = function(changes)
    local was = { matches = found, current = 2, before = 1, row = 30, top = 20, bottom = 40 }
    return vim.tbl_extend("force", was, changes or {})
  end

  t.it("nothing is drawn again while the cursor stays in one match", function()
    eq(nil, redraw.rows(shown(), shown({ before = 2 }), plain))
  end)

  t.it("a move to another match draws the rows from the old match to the new one again", function()
    eq({ 30, 35 }, redraw.rows(shown(), shown({ current = 3, before = 2, row = 34 }), plain))
    eq({ 30, 31 }, redraw.rows(shown(), shown({ current = 1, before = 0, row = 2 }), plain))
  end)

  t.it("the badge has the top row drawn again after a move between matches", function()
    eq({ 20, 35 }, redraw.rows(shown(), shown({ current = 3, before = 2, row = 34 }), { hints = false }))
  end)

  t.it("a scroll has only the old and the new top row drawn again, and only for the badge", function()
    eq({ 23, 24 }, redraw.rows(shown(), shown({ top = 23, bottom = 43 }), { hints = false }))
    eq({ 18, 21 }, redraw.rows(shown(), shown({ top = 18, bottom = 38 }), { hints = false }))
    eq(nil, redraw.rows(shown(), shown({ top = 18, bottom = 38 }), plain))
  end)

  t.it("the hints have every row on screen drawn again when the cursor passes a match", function()
    eq({ 20, 41 }, redraw.rows(shown(), shown({ before = 2 }), { badge = false }))
    eq(nil, redraw.rows(shown(), shown(), { badge = false }))
  end)

  t.it("new matches have every row on screen drawn again", function()
    eq({ 20, 41 }, redraw.rows(shown(), shown({ matches = vim.deepcopy(found) }), plain))
  end)

  t.it("a search that appears or goes has every row on screen drawn again", function()
    eq({ 20, 41 }, redraw.rows(nil, shown(), plain))
    eq({ 20, 41 }, redraw.rows(shown(), nil, plain))
    eq(nil, redraw.rows(nil, nil, plain))
  end)

  t.it("check() asks for no redraw inside one match and for one scoped redraw on the way to the next", function()
    local buf, before = vim.api.nvim_create_buf(false, true), vim.api.nvim_get_current_buf()
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "x", "foo bar", "x", "foo", "x", "x" })
    vim.fn.setreg("/", "foo")
    vim.v.hlsearch = 1
    t.finally(function()
      vim.api.nvim_set_current_buf(before)
      vim.fn.setreg("/", "")
    end)
    local win, requests = vim.api.nvim_get_current_win(), {}
    local moved = function(row, col)
      vim.api.nvim_win_set_cursor(win, { row, col })
      redraw.check(win, require("pantry.search.view").of(win, plain), plain, function(request)
        table.insert(requests, request)
      end)
    end
    moved(2, 0)
    requests = {}
    moved(2, 1)
    moved(2, 2)
    eq({}, requests)
    moved(4, 0)
    eq({ { win = win, range = { 1, 4 } } }, requests)
  end)
end)

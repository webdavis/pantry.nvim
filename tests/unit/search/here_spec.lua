local t = require("test.testutil")
local here = require("pantry.search.scope.here")
local eq = t.eq

t.describe("search here", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  t.it("the scope is the innermost node around the cursor that spans lines", function()
    local word, call, block, whole = { 4, 6, 4, 9 }, { 4, 0, 4, 12 }, { 3, 2, 6, 5 }, { 0, 0, 9, 0 }
    eq(block, here.enclosing({ word, call, block, whole }))
    eq(nil, here.enclosing({ word, call }))
  end)

  t.it("inside() keeps the matches within the scope", function()
    local at = function(row, col)
      return { row = row, col = col, end_col = col + 3 }
    end
    local found = { at(2, 0), at(3, 0), at(3, 4), at(5, 0), at(6, 2), at(6, 5), at(7, 0) }
    eq({ found[3], found[4], found[5] }, here.inside(found, { 3, 2, 6, 5 }))
    eq({}, here.inside(found, { 8, 0, 9, 0 }))
  end)

  t.it("around() finds the function or block the cursor is in", function()
    local buf = vim.api.nvim_create_buf(false, true)
    local lines = { "local x = 1", "local function f()", "  if x then", "    print(x)", "  end", "end" }
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = "lua"
    eq({ 2, 2, 4, 5 }, here.around(buf, { row = 3, col = 4 }))
    eq({ 1, 0, 5, 3 }, here.around(buf, { row = 1, col = 6 }))
    eq(nil, here.around(buf, { row = 0, col = 0 }))
    eq(nil, here.around(vim.api.nvim_create_buf(false, true), { row = 0, col = 0 }))
  end)
end)

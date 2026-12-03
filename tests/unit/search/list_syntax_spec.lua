local t = require("test.testutil")
local syntax = require("pantry.search.list.syntax")
local eq = t.eq

t.describe("search list syntax", function()
  t.after_each(function()
    vim.cmd("silent! %bwipeout!")
  end)

  t.it("captures of a source line move to the columns of its list row", function()
    local captures = {
      { 4, 2, 4, 7, "@keyword.lua" },
      { 4, 8, 4, 11, "@variable.lua" },
      { 2, 0, 6, 3, "@function.lua" },
      { 4, 0, 4, 2, "@spell.lua" },
    }
    local place = { match = { row = 4 }, shift = 3 }
    eq({
      { 5, 10, "@keyword.lua" },
      { 11, 14, "@variable.lua" },
      { 5, 17, "@function.lua" },
    }, syntax.spans(captures, place, 5, 14))
  end)

  t.it("captures() reads the highlights of one line of a highlighted buffer", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "x = 1", "local foo = 'a'" })
    eq({}, syntax.captures(buf, 1))
    vim.treesitter.start(buf, "lua")
    local found = syntax.captures(buf, 1)
    eq(
      true,
      vim.tbl_contains(found, function(capture)
        return vim.deep_equal(capture, { 1, 0, 1, 5, "@keyword.lua" })
      end, { predicate = true })
    )
    eq(
      false,
      vim.tbl_contains(found, function(capture)
        return capture[1] == 0 and capture[3] == 0
      end, { predicate = true })
    )
  end)
end)

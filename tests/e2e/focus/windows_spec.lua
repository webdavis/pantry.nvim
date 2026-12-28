local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local f = Helpers.focusing()
local eq = t.eq

local TEXT = { "one", "two", "", "four", "five", "", "seven" }

-- Gives the lines whose text has the same look as the empty cells after it.
local lit = function(win)
  n.command("redraw")
  return n.exec_lua(
    [[
    local win = ...
    local rows, info = {}, vim.fn.getwininfo(win)[1]
    for row = vim.fn.line("w0", win), vim.fn.line("w$", win) do
      local at = vim.fn.screenpos(win, row, 1)
      local after = vim.fn.screenattr(at.row, at.col + info.width - 1)
      if vim.fn.screenattr(at.row, at.col) == after then
        table.insert(rows, row)
      end
    end
    return rows
  ]],
    win
  )
end

local open_float = function(buf, enter, config)
  local place = { relative = "editor", row = 1, col = 5, width = 30, height = 7 }
  return n.api.nvim_open_win(buf, enter, vim.tbl_extend("force", place, config or {}))
end

t.describe("focus in several windows", function()
  Helpers.new_child([[require("pantry.focus").setup()]])

  t.before_each(function()
    f.open("text", TEXT)
    f.at(4)
    f.call("enable")
  end)

  t.it("dims a float that shows a file once the cursor is in it", function()
    local float = open_float(0, true)

    eq({ 3, 4, 5, 6 }, lit(float))
  end)

  t.it("keeps a zoomed float dimmed while the cursor is in another float", function()
    local float = open_float(0, true)

    open_float(n.api.nvim_create_buf(false, true), true, { row = 9, height = 1 })

    eq({ 3, 4, 5, 6 }, lit(float))
  end)

  t.it("leaves a float alone until the cursor is in it", function()
    local float = open_float(0, false)

    local preview = lit(float)
    n.api.nvim_set_current_win(float)

    eq({ { 1, 2, 3, 4, 5, 6, 7 }, { 3, 4, 5, 6 } }, { preview, lit(float) })
  end)

  t.it("a call that only looks into a preview does not count as entering it", function()
    local float = open_float(0, false)

    n.exec_lua([[vim.api.nvim_win_call(..., function() vim.cmd("redraw!") end)]], float)

    eq({ 1, 2, 3, 4, 5, 6, 7 }, lit(float))
  end)

  t.it("dims a float that the cursor entered without autocommands", function()
    local float = open_float(0, true, { noautocmd = true })
    n.command("redraw")

    eq({ 3, 4, 5, 6 }, lit(float))
  end)

  t.it("dims the float that the cursor is in when focus turns on", function()
    f.call("disable")
    local float = open_float(0, true)

    f.call("enable")

    eq({ 3, 4, 5, 6 }, lit(float))
  end)

  t.it("leaves a float with a scratch buffer alone", function()
    local scratch = n.api.nvim_create_buf(false, true)
    n.api.nvim_buf_set_lines(scratch, 0, -1, false, TEXT)

    local float = open_float(scratch, true)

    eq({ 1, 2, 3, 4, 5, 6, 7 }, lit(float))
  end)
end)

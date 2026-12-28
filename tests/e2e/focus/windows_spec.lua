local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local f = Helpers.focusing()
local eq = t.eq

local TEXT = { "one", "two", "", "four", "five", "", "seven" }

-- Gives the lines whose text has the same look as the empty cells after it. An empty line always does.
local lit = function(win)
  n.command("redraw")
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

  t.it("the lit lines of another window follow an edit above them", function()
    local other = n.api.nvim_get_current_win()
    n.command("split")
    eq({ 3, 4, 5, 6 }, lit(other))

    n.api.nvim_buf_set_lines(0, 0, 0, false, { "new", "new" })

    eq({ 5, 6, 7, 8 }, lit(other))
  end)

  t.it("reads only the lines around the cursor of a buffer without a parser", function()
    local lines = {}
    for row = 1, 20000 do
      lines[row] = row % 10 == 0 and "" or "x"
    end
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    f.at(10005)
    n.exec_lua([[
      _G.read = 0
      local get_lines = vim.api.nvim_buf_get_lines
      vim.api.nvim_buf_get_lines = function(...)
        local lines = get_lines(...)
        _G.read = _G.read + #lines
        return lines
      end
    ]])

    Helpers.type_keys("j")

    local range = n.exec_lua([[return require("pantry.focus").lit(0)]])
    eq({ first = 10001, last = 10009 }, range)
    local read = n.exec_lua("return _G.read")
    eq(true, read > 0 and read < 2000)
  end)

  t.it("the lit lines of another window follow its cursor", function()
    local other = n.api.nvim_get_current_win()
    n.command("split")

    n.api.nvim_win_set_cursor(other, { 7, 0 })

    eq({ 3, 6, 7 }, lit(other))
  end)

  t.it("tells other jars once when the lit lines of another window move", function()
    local other = n.api.nvim_get_current_win()
    n.command("split | redraw")
    n.exec_lua(
      [[
      local other = ...
      _G.told = {}
      vim.api.nvim_create_autocmd("User", {
        pattern = "PantryFocus",
        callback = function()
          table.insert(_G.told, require("pantry.focus").lit(other))
        end,
      })
    ]],
      other
    )

    n.api.nvim_win_set_cursor(other, { 7, 0 })
    n.command("redraw")
    n.command("redraw!")

    eq({ { first = 7, last = 7 } }, n.exec_lua("return _G.told"))
  end)

  t.it("does nothing in a window it never dims, such as a prompt", function()
    local scratch = n.api.nvim_create_buf(false, true)
    n.api.nvim_buf_set_lines(scratch, 0, -1, false, TEXT)
    n.command("split")
    n.api.nvim_win_set_buf(0, scratch)
    n.exec_lua([[
      _G.told = 0
      vim.api.nvim_create_autocmd("User", {
        pattern = "PantryFocus",
        callback = function()
          _G.told = _G.told + 1
        end,
      })
    ]])

    Helpers.type_keys("G")
    f.call("widen")

    eq({ 0, vim.NIL }, { n.exec_lua("return _G.told"), n.exec_lua([[return require("pantry.focus").lit(0)]]) })
  end)
end)

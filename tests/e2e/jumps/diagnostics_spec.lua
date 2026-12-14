local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local diagnose = function()
  j.open("text", { "a", "b", "c", "d", "e", "f", "g" })
  n.exec_lua([[
    local severity = vim.diagnostic.severity
    local at = function(row, level)
      return { lnum = row - 1, col = 0, message = "m", severity = level }
    end
    vim.diagnostic.set(vim.api.nvim_create_namespace("test"), 0, {
      at(2, severity.ERROR),
      at(3, severity.WARN),
      at(4, severity.ERROR),
      at(5, severity.WARN),
      at(6, severity.ERROR),
    })
  ]])
end

t.describe("jumps diagnostics", function()
  Helpers.jumps_child()

  t.it("]E goes to the next error and skips warnings", function()
    diagnose()
    j.at(1)
    eq(2, j.press("]E"))
    eq(4, j.press("]E"))
  end)

  t.it("[E goes to the previous error", function()
    diagnose()
    j.at(7)
    eq(6, j.press("[E"))
  end)

  t.it("]W goes to the next warning and skips errors", function()
    diagnose()
    j.at(1)
    eq(3, j.press("]W"))
    eq(5, j.press("]W"))
  end)

  t.it("[W goes to the previous warning", function()
    diagnose()
    j.at(7)
    eq(5, j.press("[W"))
  end)

  t.it("jumps to the updated diagnostic position after inserting a line", function()
    diagnose()
    n.api.nvim_buf_set_lines(0, 0, 0, false, { "new" })
    j.at(1)

    local target = j.press("]E")

    eq(3, target)
  end)

  t.it("a counted jump after an edit follows the native diagnostic positions", function()
    diagnose()
    n.api.nvim_buf_set_lines(0, 0, 0, false, { "new" })
    j.at(1)
    local expected = n.exec_lua([[
      vim.diagnostic.jump({ count = 2, severity = vim.diagnostic.severity.ERROR })
      return vim.api.nvim_win_get_cursor(0)[1]
    ]])
    j.at(1)

    local target = j.press("2]E")

    eq(expected, target)
  end)

  t.it("jumps from the configured position", function()
    diagnose()
    n.exec_lua([[vim.diagnostic.config({ jump = { pos = { 4, 0 } } })]])

    local target = j.press("]E")

    eq(6, target)
  end)

  t.it("jumps in the configured window", function()
    diagnose()
    j.at(5)
    local original = n.api.nvim_get_current_win()
    n.command("new")
    local preferred = n.api.nvim_get_current_win()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "first", "second" })
    n.exec_lua(
      [[
      local original, preferred = ...
      vim.diagnostic.set(vim.api.nvim_create_namespace("test"), 0, {
        { lnum = 1, col = 0, message = "m", severity = vim.diagnostic.severity.ERROR },
      })
      vim.diagnostic.config({ jump = { winid = preferred } })
    ]],
      original,
      preferred
    )
    n.api.nvim_set_current_win(original)

    j.press("]E")

    eq({ 2, 0 }, n.api.nvim_win_get_cursor(preferred))
  end)
end)

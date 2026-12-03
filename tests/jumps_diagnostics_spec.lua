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

  t.it("a count skips errors", function()
    diagnose()
    j.at(1)
    eq(6, j.press("3]E"))
  end)
end)

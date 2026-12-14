local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

local failing_provider = [[
  local fail = { "sh", "-c", "cat >/dev/null; exit 1" }
  local old = { "sh", "-c", "echo old" }
  vim.g.clipboard = {
    name = "failing",
    copy = { ["+"] = fail, ["*"] = fail },
    paste = { ["+"] = old, ["*"] = old },
    cache_enabled = 0,
  }
]]

local warnings = function()
  return vim.tbl_filter(function(notice)
    return notice.level == vim.log.levels.WARN
  end, c.notices())
end

t.describe("clipboard provider", function()
  c.new_child()

  t.before_each(function()
    n.exec_lua(failing_provider)
  end)

  t.it("a copy warns in place of Copied when the clipboard command fails, every time", function()
    c.setup('{ keys = { gy = "line" } }')
    c.open({ "token=secret" })

    c.press("gy", "gy")

    eq({
      { message = "Not copied: the clipboard command failed", level = vim.log.levels.WARN },
      { message = "Not copied: the clipboard command failed", level = vim.log.levels.WARN },
    }, c.notices())
  end)

  t.it("the operator warns in place of Copied when the clipboard command fails", function()
    c.setup()
    c.map_operator("gy")
    c.open({ "two words" })

    c.press("gyiw")

    eq({ { message = "Not copied: the clipboard command failed", level = vim.log.levels.WARN } }, warnings())
  end)
end)

t.describe("clipboard provider that works", function()
  c.new_child()

  t.it("an earlier failed shell command does not make a working copy look failed", function()
    c.setup('{ keys = { gy = "line" } }')
    n.fn.system("exit 3")
    c.open({ "one" })

    c.press("gy")

    eq({ { message = "Copied line", level = vim.log.levels.INFO } }, c.notices())
  end)
end)

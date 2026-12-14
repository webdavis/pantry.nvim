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

  local failing_probe = function()
    n.exec_lua([[
      vim.api.nvim_create_autocmd("SourcePost", {
        pattern = "*/autoload/provider/clipboard.vim",
        callback = function()
          vim.fn.system("exit 3")
        end,
      })
    ]])
  end

  t.it("a shell command that fails while Neovim looks for the provider does not fail the first motion", function()
    failing_probe()
    c.setup()
    c.map_operator("gy")
    c.open({ "one" })

    c.press("gyiw")

    eq({ { message = "Copied 3 characters", level = vim.log.levels.INFO } }, c.notices())
  end)
end)

t.describe("clipboard without a provider", function()
  c.new_child()

  t.before_each(function()
    n.exec_lua([[vim.g.loaded_clipboard_provider = 1]])
  end)

  t.it("a copy warns that there is no provider and leaves the unnamed register as it was", function()
    c.setup('{ keys = { gy = "line" } }')
    c.open({ "one" })
    c.press("yy")

    c.press("gy")

    eq({ { message = "Not copied: no clipboard provider", level = vim.log.levels.WARN } }, c.notices())
    eq("one\n", n.fn.getreg('"'))
  end)

  t.it("the operator warns that there is no provider", function()
    c.setup()
    c.map_operator("gy")
    c.open({ "two words" })

    c.press("gyiw")

    eq({ { message = "Not copied: no clipboard provider", level = vim.log.levels.WARN } }, c.notices())
  end)
end)

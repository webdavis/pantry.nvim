local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

t.describe("clipboard state", function()
  Helpers.new_child()

  t.it("message copies the last message, or says there is none", function()
    c.setup()
    n.command("messages clear")

    n.exec_lua([[require("pantry.clipboard").copy("message")]])
    n.command("echomsg 'first jar'")
    n.command("echomsg 'jar sealed'")
    n.exec_lua([[require("pantry.clipboard").copy("message")]])

    eq({
      { message = "Nothing to copy: no message yet", level = vim.log.levels.WARN },
      { message = "Copied: jar sealed", level = vim.log.levels.INFO },
    }, c.notices())
    eq("jar sealed", c.text())
  end)
end)

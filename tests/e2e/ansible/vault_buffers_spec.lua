local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open = function(root)
  n.command("edit " .. root .. "/vault.yml")
  v.wait_decrypted(root .. "/vault.yml")
end

t.describe("ansible vault buffers", function()
  Helpers.new_child()

  t.it("gf in a vault reopened after :bdelete echoes none of its text", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    open(root)
    n.command("bdelete")
    open(root)
    n.api.nvim_win_set_cursor(0, { 1, 22 })

    n.api.nvim_input("gf")

    v.wait_notice("gf follows only vault_ variables")
    eq({}, v.leaks())
  end)
end)

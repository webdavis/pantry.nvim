local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

t.describe("ansible vault password", function()
  Helpers.new_child()

  t.it("a wrong password leaves the buffer as the file is and says so in one line", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default, ["pw.txt"] = { "not-the-password" } })
    v.setup()

    n.command("edit " .. root .. "/vault.yml")

    eq(
      { v.VAULTS.default, false, { "ansible: vault.yml stays encrypted: wrong vault password" } },
      { v.lines(), n.api.nvim_get_option_value("modified", { buf = 0 }), v.notices() }
    )
  end)
end)

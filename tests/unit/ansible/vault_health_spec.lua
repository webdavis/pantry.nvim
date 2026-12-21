local t = require("test.testutil")
local health = require("pantry.ansible.vault.present.health")
local eq = t.eq

local make_facts = function(fields)
  return vim.tbl_extend("force", { root = "/lab", argv = { "uv", "run", "ansible-vault" }, found = true }, fields)
end

t.describe("ansible vault health", function()
  t.it("names the ansible-vault the project runs and its password source", function()
    local lines = health.lines(make_facts({ password = true }))

    eq({
      { "ok", "vault: /lab runs uv run ansible-vault" },
      { "ok", "vault: /lab names a vault password source" },
    }, lines)
  end)

  t.it("warns when ansible-vault is missing, and says the password is asked without a source", function()
    local lines = health.lines(make_facts({ argv = { "ansible-vault" }, found = false, password = false }))

    eq({
      { "warn", "vault: /lab runs ansible-vault, which is not installed. Vaults stay encrypted." },
      { "info", "vault: /lab names no vault password source, so the jar asks for the password, hidden." },
    }, lines)
  end)

  t.it("says no vault is checked outside an Ansible project", function()
    eq({ { "info", "vault: no ansible.cfg above the working folder, so no vault is checked." } }, health.lines({}))
  end)
end)

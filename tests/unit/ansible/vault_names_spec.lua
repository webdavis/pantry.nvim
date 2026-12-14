local t = require("test.testutil")
local names = require("pantry.ansible.vault.core.names")
local eq = t.eq

t.describe("ansible vault names", function()
  t.it("the cursor anywhere on a vault_ variable names it, and on any other word names nothing", function()
    local line = 'password: "{{ vault_db_password }}" # db_password'

    eq({ "vault_db_password", "vault_db_password", nil, nil }, {
      names.variable(line, 14),
      names.variable(line, 30),
      names.variable(line, 3),
      names.variable(line, 40),
    })
  end)

  t.it("a vault defines a variable on the line that starts with its key", function()
    local lines = { "---", "vault_db_password_old: x", "  vault_db_password : y" }

    eq({ 3, nil }, { names.defines(lines, "vault_db_password"), names.defines(lines, "vault_api_token") })
  end)

  t.it("vaults in the folder of the file come first, then the others by path", function()
    local paths = { "/lab/host_vars/web/vault.yml", "/lab/group_vars/all/vault.yml", "/lab/group_vars/db/vault.yml" }

    eq(
      { "/lab/group_vars/db/vault.yml", "/lab/group_vars/all/vault.yml", "/lab/host_vars/web/vault.yml" },
      names.order(paths, "/lab/group_vars/db")
    )
  end)
end)

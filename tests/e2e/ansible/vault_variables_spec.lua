local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open_vars = function()
  local root = v.project({
    ["group_vars/all/vars.yml"] = { "---", 'api_token: "{{ vault_api_token }}"', 'other: "{{ vault_missing }}"' },
    ["group_vars/all/vault.yml"] = v.VAULTS.default,
  })
  v.setup()
  n.command("set columns=160")
  n.command("edit " .. root .. "/group_vars/all/vars.yml")
  return root
end

t.describe("ansible vault variables", function()
  Helpers.new_child()

  t.it("gf on a vault_ variable opens the vault, decrypted, at that variable", function()
    v.needs_ansible()
    local root = open_vars()
    n.api.nvim_win_set_cursor(0, { 2, 20 })

    Helpers.type_keys("gf")

    v.wait_decrypted(root .. "/group_vars/all/vault.yml")
    eq(2, n.api.nvim_win_get_cursor(0)[1])
  end)

  t.it("K on a vault_ variable names the vault that defines it, and never its value", function()
    v.needs_ansible()
    open_vars()
    n.api.nvim_win_set_cursor(0, { 2, 20 })

    Helpers.type_keys("K")

    v.wait_float()
    eq({ { { "vault_api_token is in the vault group_vars/all/vault.yml:2" } }, {} }, { v.floats(), v.leaks() })
  end)

  t.it("a vault_ variable that no vault defines says so", function()
    v.needs_ansible()
    open_vars()
    n.api.nvim_win_set_cursor(0, { 3, 16 })

    Helpers.type_keys("gf")

    v.wait_notice("no vault of the project defines vault_missing")
  end)
end)

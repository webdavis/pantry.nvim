local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

t.describe("ansible vault files", function()
  Helpers.new_child()

  t.it("an ansible-vault killed while it decrypts leaves the vault encrypted and says so", function()
    v.needs_ansible()
    local root = v.project(
      { ["vault.yml"] = v.VAULTS.default },
      { before = 'case "$1" in encrypt) ;; *) kill -9 $$;; esac' }
    )
    v.setup()
    n.command("set columns=160")

    n.command("edit " .. root .. "/vault.yml")

    eq({ v.VAULTS.default, vim.NIL, { "ansible: vault.yml stays encrypted: ansible-vault failed" } }, {
      v.lines(),
      n.fn.getbufvar("%", "pantry_ansible_vault", vim.NIL),
      v.notices(),
    })
  end)

  t.it("an encrypted file in an Ansible project opens decrypted", function()
    v.needs_ansible()
    local root = v.project({ ["group_vars/all/vault.yml"] = v.VAULTS.default })
    v.setup()

    n.command("edit " .. root .. "/group_vars/all/vault.yml")

    eq({ v.SECRETS.default, true }, { v.lines(), n.api.nvim_buf_get_var(0, "pantry_ansible_vault") })
  end)

  t.it("a save writes the file encrypted again, under the vault ID in its header", function()
    v.needs_ansible()
    local root = v.project({ ["dev.yml"] = v.VAULTS.dev }, { password = "identity" })
    v.setup()
    n.command("edit " .. root .. "/dev.yml")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "vault_db_password: MARKER-new-0e1" })

    n.command("write")

    local path = root .. "/dev.yml"
    eq(
      { "$ANSIBLE_VAULT;1.2;AES256;dev", { "vault_db_password: MARKER-new-0e1" }, false },
      { v.header(path), v.decrypt(path), n.api.nvim_get_option_value("modified", { buf = 0 }) }
    )
  end)

  t.it("a save that changes nothing leaves the file as it was", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! xu")

    n.command("write")

    eq(v.VAULTS.default, vim.fn.readfile(root .. "/vault.yml"))
  end)

  t.it("the jar's keys map in a decrypted vault, even one yamlect did not name Ansible", function()
    v.needs_ansible()
    local root = v.project({ ["secrets"] = v.VAULTS.default })
    v.setup({ keys = { ["<leader>ar"] = "run" } })

    n.command("edit " .. root .. "/secrets")

    eq(1, n.fn.maparg("<Bslash>ar", "n", false, true).buffer)
  end)
end)

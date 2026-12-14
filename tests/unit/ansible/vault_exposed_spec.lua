local t = require("test.testutil")
local exposed = require("pantry.ansible.vault.core.exposed")
local eq = t.eq

local SECRET = { "---", "vault_db_password: hunter2" }

t.describe("ansible vault named but not encrypted", function()
  t.it("a YAML file with vault as a word of its name is named like a vault", function()
    local names = { "vault", "vault.yml", "vault.yaml", "prod.vault.yml", "vault_prod.yml", "my-vault.yml" }

    eq(
      { true, true, true, true, true, true },
      vim.tbl_map(function(name)
        return exposed.named_like_vault(name)
      end, names)
    )
  end)

  t.it("a name where vault is only part of a word, or a file that is not YAML, is not named like a vault", function()
    local names = { "vaulted.yml", "myvault.yml", "vault.hcl", "vault.yml.j2", "main.yml" }

    eq(
      { false, false, false, false, false },
      vim.tbl_map(function(name)
        return exposed.named_like_vault(name)
      end, names)
    )
  end)

  t.it("warns about a file named like a vault that holds plain values", function()
    eq(true, exposed.warns("vault.yml", SECRET))
  end)

  t.it("does not warn about an encrypted file, inline !vault values, or a file with nothing in it", function()
    eq({ false, false, false, false }, {
      exposed.warns("vault.yml", { "$ANSIBLE_VAULT;1.1;AES256", "3961" }),
      exposed.warns("vault.yml", { "---", "vault_db_password: !vault |", "  $ANSIBLE_VAULT;1.1;AES256", "  3961" }),
      exposed.warns("vault.yml", { "---", "# filled in later", "" }),
      exposed.warns("vars.yml", SECRET),
    })
  end)
end)

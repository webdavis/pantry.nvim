local t = require("test.testutil")
local config = require("pantry.ansible.vault.core.config")
local eq = t.eq

t.describe("ansible vault config", function()
  t.it("a password file or identity list in the defaults of ansible.cfg is a password source", function()
    eq({ true, true }, {
      config.has_password_source({}, { "[defaults]", "inventory = hosts", "vault_password_file = ~/.pw" }),
      config.has_password_source({}, { "[defaults]", "vault_identity_list: dev@pw, prod@prompt" }),
    })
  end)

  t.it("the environment variables are a password source", function()
    eq({ true, true }, {
      config.has_password_source({ ANSIBLE_VAULT_PASSWORD_FILE = "pw.txt" }, {}),
      config.has_password_source({ ANSIBLE_VAULT_IDENTITY_LIST = "dev@pw.txt" }, {}),
    })
  end)

  t.it("empty values, other sections and comments are no password source", function()
    eq({ false, false, false }, {
      config.has_password_source({ ANSIBLE_VAULT_PASSWORD_FILE = "" }, { "[defaults]", "vault_password_file =" }),
      config.has_password_source({}, { "[ssh_connection]", "vault_password_file = pw" }),
      config.has_password_source({}, { "[defaults]", "# vault_password_file = pw" }),
    })
  end)
end)

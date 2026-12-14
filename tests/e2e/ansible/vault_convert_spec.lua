local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local PLAIN = { "vault_db_password: MARKER-plain-3e1" }

local on_encrypt = function(shell)
  return ('case "$1" in encrypt) %s;; esac'):format(shell)
end

local open_plain = function(opts)
  local root = v.project({ ["secrets.yml"] = PLAIN }, opts)
  v.setup()
  n.command("set columns=160")
  n.command("edit " .. root .. "/secrets.yml")
  return root
end

local guarded = function()
  return {
    n.api.nvim_get_option_value("swapfile", { buf = 0 }),
    n.api.nvim_get_option_value("modified", { buf = 0 }),
    n.eval("get(b:, 'pantry_ansible_vault', v:false)"),
  }
end

t.describe("ansible vault encrypt", function()
  Helpers.new_child()

  t.it("encrypts the plain file with the project's vault ID and keeps it open decrypted", function()
    v.needs_ansible()
    local root = open_plain({ password = "identity" })

    n.command("Ansible vault encrypt")

    eq(
      { "$ANSIBLE_VAULT;1.2;AES256;dev", PLAIN, PLAIN, { false, false, true } },
      { v.header(root .. "/secrets.yml"), v.decrypt(root .. "/secrets.yml"), v.lines(), guarded() }
    )
  end)

  t.it("asks which vault ID to use when the project has several", function()
    v.needs_ansible()
    local root = open_plain({ password = "identities" })
    n.api.nvim_input(":Ansible vault encrypt<CR>")
    v.wait_for_prompt()

    n.api.nvim_input("<C-u>prod<CR>")

    v.wait_for("return vim.b.pantry_ansible_vault == true")
    eq("$ANSIBLE_VAULT;1.2;AES256;prod", v.header(root .. "/secrets.yml"))
  end)

  t.it("a failed encrypt leaves the file plain and says why", function()
    v.needs_ansible()
    local root = open_plain({ before = on_encrypt('echo "[ERROR]: scratch failure" >&2; exit 1') })

    n.command("Ansible vault encrypt")

    eq({
      PLAIN,
      { false },
      { "ansible: secrets.yml is not saved, the file is unchanged: ansible-vault said scratch failure" },
    }, {
      vim.fn.readfile(root .. "/secrets.yml"),
      { n.eval("get(b:, 'pantry_ansible_vault', v:false)") },
      v.notices(),
    })
  end)
end)

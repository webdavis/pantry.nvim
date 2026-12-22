local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local warnings = function()
  return n.exec_lua([[
    return vim.tbl_map(function(found)
      return { found.lnum, found.severity, found.message }
    end, vim.diagnostic.get(0))
  ]])
end

local WARNING = {
  0,
  vim.diagnostic.severity.WARN,
  "vault.yml is named like a vault but is not encrypted. :Ansible vault encrypt encrypts it.",
}

t.describe("ansible vault named but not encrypted", function()
  Helpers.new_child()

  t.it("a file named like a vault that is not encrypted gets a warning on its first line", function()
    local root = v.project({ ["group_vars/all/vault.yml"] = { "---", "vault_db_password: MARKER-plain-94" } })
    v.setup()

    n.command("edit " .. root .. "/group_vars/all/vault.yml")

    eq({ WARNING }, warnings())
  end)

  t.it("an encrypted vault, open decrypted, gets no warning", function()
    v.needs_ansible()
    local root = v.project({ ["group_vars/all/vault.yml"] = v.VAULTS.default })
    v.setup()

    n.command("edit " .. root .. "/group_vars/all/vault.yml")
    v.wait_decrypted(root .. "/group_vars/all/vault.yml")

    eq({}, warnings())
  end)

  t.it("the warning goes once the file is saved with inline !vault values, and on disable", function()
    local root = v.project({ ["vault.yml"] = { "---", "vault_db_password: MARKER-plain-95" } })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    n.api.nvim_buf_set_lines(0, 1, 2, false, { "vault_db_password: !vault |", "  $ANSIBLE_VAULT;1.1;AES256" })

    n.command("write")
    local saved = warnings()
    n.api.nvim_buf_set_lines(0, 1, -1, false, { "vault_db_password: MARKER-plain-95" })
    n.command("write")
    n.exec_lua([[require("pantry.ansible").disable()]])

    eq({ {}, {} }, { saved, warnings() })
  end)

  t.it("opening a file without the warning or the quickfix list changes no diagnostics", function()
    local root = v.project({ ["group_vars/all/vars.yml"] = { "---", "db_user: app" } })
    local file = n.fn.tempname() .. ".yml"
    n.fn.writefile({ "---", "db_user: app" }, file)
    v.setup()
    n.command("edit " .. root .. "/group_vars/all/vars.yml")
    n.exec_lua([[
      _G.changed = {}
      vim.api.nvim_create_autocmd("DiagnosticChanged", {
        callback = function(event)
          table.insert(_G.changed, vim.api.nvim_buf_get_name(event.buf))
        end,
      })
    ]])

    n.command("edit " .. file)
    n.fn.setqflist({ { filename = file, lnum = 2 } })
    n.command("copen")

    eq({}, n.exec_lua("return _G.changed"))
  end)
end)

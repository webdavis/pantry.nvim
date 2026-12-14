local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local SITE = {
  "- hosts: all",
  "  tasks:",
  '    - command: "true"',
  "      notify: restart web",
}

local messages = function()
  return n.exec_lua([[
    return vim.tbl_map(function(item)
      return ("%d:%d %s"):format(item.lnum + 1, item.col, item.message)
    end, vim.diagnostic.get(0))
  ]])
end

t.describe("ansible warnings", function()
  Helpers.new_child()

  t.it("a file shows its warnings as diagnostics when it opens, and again after a save", function()
    local root = ansible.project({ ["site.yml"] = SITE })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    local opened = messages()

    n.api.nvim_buf_set_lines(0, -1, -1, false, { "  handlers:", "    - name: restart web", '      command: "true"' })
    n.command("write")

    eq({ "4:14 No handler named restart web" }, opened)
    eq({}, messages())
  end)

  t.it("an edit updates the warnings without a save", function()
    local root = ansible.project({ ["site.yml"] = SITE })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")

    n.api.nvim_buf_set_lines(0, -1, -1, false, { "  handlers:", "    - name: restart web", '      command: "true"' })
    n.command("doautocmd TextChanged")

    ansible.wait_for("return #vim.diagnostic.get(0) == 0")
  end)

  t.it("turning the jar off removes the warnings", function()
    local root = ansible.project({ ["site.yml"] = SITE })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")

    n.exec_lua("require('pantry.ansible').disable()")

    eq({}, messages())
  end)

  t.it("a vault_ variable defined only in an encrypted vault gets no warning, even with the vault open", function()
    v.needs_ansible()
    local root = v.project({
      ["group_vars/all/vault.yml"] = v.VAULTS.default,
      ["site.yml"] = { "- hosts: all", "  tasks:", '    - debug: msg="{{ vault_db_password }} {{ nowhere }}"' },
    })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    local closed = messages()
    n.command("edit " .. root .. "/group_vars/all/vault.yml")
    v.wait_decrypted(root .. "/group_vars/all/vault.yml")
    n.command("edit " .. root .. "/site.yml")
    n.command("doautocmd TextChanged")
    vim.uv.sleep(400)

    eq({ "3:45 nowhere is defined nowhere in the project" }, closed)
    eq(closed, messages())
    eq({}, v.leaks())
  end)
end)

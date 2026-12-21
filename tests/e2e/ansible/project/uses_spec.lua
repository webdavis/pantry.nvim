local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

t.describe("ansible uses", function()
  Helpers.new_child()

  t.it("the uses key lists the uses of the variable under the cursor in a new quickfix list", function()
    local root = ansible.project({
      ["group_vars/all.yml"] = { "port: 80" },
      ["site.yml"] = ansible.playbook({ '- debug: msg="{{ port }}"', "  when: port > 10" }),
      ["templates/site.conf.j2"] = { "listen {{ port }};" },
    })
    ansible.setup({ keys = { ["<leader>au"] = "uses" } })
    n.command("edit " .. root .. "/group_vars/all.yml")

    Helpers.type_keys("<Bslash>au")

    local list = n.fn.getqflist({ title = 1, items = 1 })
    eq("ansible: uses of variable port", list.title)
    eq(
      {
        { "site.yml", 6, '- debug: msg="{{ port }}"' },
        { "site.yml", 7, "when: port > 10" },
        { "templates/site.conf.j2", 1, "listen {{ port }};" },
      },
      vim.tbl_map(function(item)
        return { n.fn.bufname(item.bufnr):sub(#root + 2), item.lnum, item.text }
      end, list.items)
    )
  end)

  t.it("uses on a line with nothing to find says so", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all", "  gather_facts: false" } })
    ansible.setup()
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(2, 3)

    n.command("Ansible uses")

    eq({ "ansible: no role, handler, variable or template here" }, ansible.notices())
  end)

  t.it("uses in a decrypted vault reads none of its text and says why", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    ansible.setup()
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    n.fn.cursor(1, 3)

    n.command("Ansible uses")

    eq("ansible: this action reads no decrypted vault", ansible.notices()[#ansible.notices()])
    eq({}, v.leaks())
  end)
end)

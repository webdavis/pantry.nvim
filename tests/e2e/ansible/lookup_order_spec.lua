local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Break",
  "  command: sh -c 'exit 3'",
  "- name: Never reached",
  "  include_tasks: later.yml",
})

local card_open = function()
  return n.exec_lua("return vim.api.nvim_win_get_config(0).relative ~= ''")
end

t.describe("ansible K order", function()
  Helpers.new_child()

  t.it(
    "a decrypted vault answers K first, then a task with results opens its card, then the project describes a line, other lines keep the earlier K",
    function()
      local command = ansible.needs_ansible()
      local vaults = v.project({ ["vault.yml"] = v.VAULTS.default })
      local root = ansible.project({ ["site.yml"] = PLAYBOOK, ["later.yml"] = { "- debug: msg=later" } })
      n.command("set columns=160")
      n.exec_lua([[vim.keymap.set("n", "K", function() _G.earlier = (_G.earlier or 0) + 1 end)]])
      ansible.setup({ command = command })
      n.command("edit " .. root .. "/site.yml")
      n.command("Ansible run")
      ansible.wait_notice("ansible #1 site.yml failed")

      n.command("1")
      Helpers.type_keys("K")
      local plain = { card_open(), n.exec_lua("return _G.earlier") }
      n.command("6")
      Helpers.type_keys("K")
      local task = { card_open(), n.exec_lua("return _G.earlier") }
      n.command("close")
      n.fn.cursor(9, 24)
      Helpers.type_keys("K")
      local described = { v.floats()[1][1], n.exec_lua("return _G.earlier") }
      n.command("fclose! | edit " .. vaults .. "/vault.yml")
      v.wait_decrypted(vaults .. "/vault.yml")
      Helpers.type_keys("K")

      eq({ { false, 1 }, { true, 1 }, { "**later.yml**", 1 } }, { plain, task, described })
      eq({ { { "vault_db_password is in the vault vault.yml:1" } }, {} }, { v.floats(), v.leaks() })
    end
  )
end)

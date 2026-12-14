local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local ROLE = { "- name: Greet", "  debug:", '    msg: "{{ greeting }}"' }

t.describe("ansible role run", function()
  Helpers.new_child()

  t.it(
    "run in a role's file asks for hosts and runs only that role on them, with the vars beside the playbooks",
    function()
      local command = ansible.needs_ansible()
      local root = ansible.project({
        ["roles/greet/tasks/main.yml"] = ROLE,
        ["group_vars/all.yml"] = { "greeting: from group_vars" },
        ["ansible.cfg"] = { "[defaults]", "inventory = inventory/hosts.ini" },
        ["inventory/hosts.ini"] = { "localhost ansible_connection=local ansible_python_interpreter=auto_silent" },
      })
      ansible.setup({ keys = { ["<leader>ar"] = "run" }, command = command })
      n.command("edit " .. root .. "/roles/greet/tasks/main.yml")

      Helpers.type_keys("<Bslash>ar")
      local asked = n.fn.getcmdline() == "" and n.api.nvim_get_mode().mode
      Helpers.type_keys("localhost<CR>")

      eq("c", asked)
      ansible.wait_notice("ansible #1 greet done  1 ok")
      local output = n.exec_lua([[
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].buftype == "terminal" then
          return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
        end
      end
    ]])
      t.matches("from group_vars", output)
      eq({}, vim.fn.glob(root .. "/.pantry-role-*", true, true))
    end
  )

  t.it("an empty answer runs nothing", function()
    local root = ansible.project({ ["roles/greet/tasks/main.yml"] = ROLE })
    ansible.setup({ command = { "false" } })
    n.command("edit " .. root .. "/roles/greet/tasks/main.yml")

    n.api.nvim_input(":Ansible run<CR>")
    n.api.nvim_input("<CR>")

    eq(
      false,
      n.exec_lua(
        "return vim.iter(vim.api.nvim_list_bufs()):any(function(buf) return vim.bo[buf].buftype == 'terminal' end)"
      )
    )
  end)
end)

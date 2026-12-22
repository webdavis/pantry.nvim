local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local prompting_play = function(name)
  return {
    "- name: " .. name,
    "  hosts: localhost",
    "  connection: local",
    "  gather_facts: false",
    "  vars_prompt:",
    "    - name: deploy_password",
    "      prompt: Deploy password",
    "      private: true",
    "  tasks:",
    "    - name: Use it",
    "      debug:",
    '        msg: "{{ deploy_password | length }} characters"',
  }
end

local floating = function()
  return n.exec_lua([[
    return #vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative ~= ""
    end, vim.api.nvim_list_wins())
  ]])
end

t.describe("ansible password prompt", function()
  Helpers.new_child()

  t.it(
    "a password asked at the start opens the view on the run with the cursor on the question, and the answer typed there goes to Ansible",
    function()
      local command = ansible.needs_ansible()
      local root = ansible.project({ ["site.yml"] = prompting_play("Prompting play") })
      ansible.setup({ command = command })
      n.command("edit " .. root .. "/site.yml")
      n.command("Ansible run")

      ansible.wait_for("return vim.bo.buftype == 'terminal'")
      local mode, line = n.api.nvim_get_mode().mode, n.fn.getline(".")
      Helpers.type_keys("i", "s3cret", "<CR>", "<C-\\><C-n>")

      eq("nt", mode)
      t.matches("Deploy password", line)
      ansible.wait_notice("ansible #1 site.yml done  1 ok")
      local terminal = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
      t.matches("6 characters", terminal)
      eq(nil, n.exec_lua("return vim.fn.execute('messages')"):find("s3cret", 1, true))
    end
  )

  t.it("a password asked later leaves the view hidden and says which key shows the run", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({
      keys = { ["<leader>av"] = "view" },
      command = { "sh", "-c", "echo 'PLAY [First play] ***'; printf 'Deploy password: '; read answer" },
    })
    n.command("edit " .. root .. "/site.yml")

    n.command("Ansible run")

    ansible.wait_notice("ansible #1 site.yml waits for a password. <leader>av shows it.")
    eq({ 0, root .. "/site.yml" }, { floating(), n.api.nvim_buf_get_name(0) })
  end)
end)

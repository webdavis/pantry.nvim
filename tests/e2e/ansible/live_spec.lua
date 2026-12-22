local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Say hello",
  "  debug:",
  "    msg: hi",
  "- name: Wait",
  "  command: sleep 30",
})

local head = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype == "pantry-ansible-header" then
        return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      end
    end
  ]])
end

local wait_for_head = function(pattern)
  ansible.wait_for(
    [[for _, win in ipairs(vim.api.nvim_list_wins()) do
        local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
        if table.concat(lines, "\n"):find(arg) then return true end
      end]],
    pattern
  )
end

local open = function(playbook, opts)
  local root = ansible.project({ ["site.yml"] = playbook })
  ansible.setup(opts)
  n.command("edit " .. root .. "/site.yml")
  n.command("Ansible run")
  n.command("Ansible view")
end

t.describe("ansible live lines", function()
  Helpers.new_child()

  t.it("the top lines follow the play, task n of m and the hosts of that task", function()
    open(PLAYBOOK, { command = ansible.needs_ansible() })

    wait_for_head("2/2  Wait")
    wait_for_head("1 running")

    local lines = head()
    t.matches("^running  ·  Scratch play%s+00:%d%d$", lines[1])
    t.matches("^2/2  Wait%s+1 running$", lines[2])
  end)

  t.it("a failed run says how it ended in the top lines, with the recap, and the notice counts it", function()
    open(ansible.playbook({ "- name: Break", "  fail:", "    msg: broken" }), { command = ansible.needs_ansible() })

    ansible.wait_notice("ansible #1 site.yml failed  1 failed  00:")

    t.matches("^failed · exit 2%s+00:%d%d$", head()[1])
    t.matches("^localhost  ·  Break%s+1 failed$", head()[2])
  end)

  t.it("without the callback the view says terminal only and the run still ends with a notice", function()
    open({ "- hosts: all" }, { command = { "sh", "-c", "echo 'PLAY [Scratch play] ***'" } })

    ansible.wait_notice("ansible #1 site.yml done · exit 0")

    eq("Terminal only", head()[2])
  end)
end)

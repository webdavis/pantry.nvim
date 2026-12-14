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
      local first = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
      if vim.api.nvim_win_get_config(win).relative ~= "" and first:match("^  #") then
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
    ansible.needs_ansible()
    open(PLAYBOOK)

    wait_for_head("2/2  Wait")
    wait_for_head("1 running")

    local lines = head()
    t.matches("Scratch play$", lines[1])
    eq({ "  2/2  Wait", "  1 running  0 ok  0 changed  0 failed  0 skipped" }, { lines[2], lines[3] })
  end)

  t.it("a failed host shows in the top lines and the notice counts it from the recap", function()
    ansible.needs_ansible()
    open(ansible.playbook({ "- name: Break", "  fail:", "    msg: broken" }))

    ansible.wait_notice("ansible #1 site.yml failed  1 failed  00:")

    eq({ "  1/1  Break", "  1 failed" }, { head()[2], head()[3] })
    t.matches("failed · exit 2$", head()[1])
  end)

  t.it("without the callback the view says terminal only and the run still ends with a notice", function()
    ansible.needs_ansible()
    local command = vim.list_extend({ "env", "-u", "PANTRY_ANSIBLE_SOCKET" }, ansible.ansible())
    open(ansible.playbook({ "- name: Say hello", "  debug:", "    msg: hi" }), { command = command })

    ansible.wait_notice("ansible #1 site.yml done · exit 0")

    eq("  Terminal only", head()[2])
  end)
end)

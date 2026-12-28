local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local PLAYBOOK = ansible.playbook({
  "- name: Wait a moment",
  "  command: sleep 2",
  "- name: Break",
  "  fail:",
  "    msg: broken",
})

local open = function(command)
  local root = ansible.project({ ["site.yml"] = PLAYBOOK })
  ansible.setup({ command = command })
  n.command("edit " .. root .. "/site.yml")
  return root
end

local run = function(notice)
  n.command("Ansible run")
  ansible.wait_notice(notice)
end

t.describe("ansible result badges", function()
  Helpers.new_child()

  t.it("after a run each task's name line shows its outcome and time after the source", function()
    local command = ansible.needs_ansible()
    open(command)

    run("ansible #1 site.yml failed")

    t.matches("^%- name: Wait a moment +changed 1  %ds$", screen.line(6))
    t.matches("^%- name: Break +failed 1  %d+s$", screen.line(8))
    eq("command: sleep 2", screen.line(7))
  end)

  t.it("a narrow window shows the short marks, and no badge where the source leaves no room", function()
    local command = ansible.needs_ansible()
    open(command)
    n.command("vsplit | vertical resize 24 | setlocal nowrap")

    run("ansible #1 site.yml failed")

    t.matches("^%- name: Break +!1 %d+s", screen.line(8))
    t.matches("^%- name: Wait a momen│", screen.line(6))
  end)

  t.it("a change to the file clears its badges", function()
    local command = ansible.needs_ansible()
    open(command)
    run("ansible #1 site.yml failed")

    n.feed("ggO# note<Esc>")

    eq("- name: Break", screen.line(9))
  end)

  t.it("a new run of the playbook clears the badges of the last one", function()
    local command = ansible.needs_ansible()
    open(command)
    run("ansible #1 site.yml failed")

    n.command("Ansible run")

    eq("- name: Break", screen.line(8))
  end)

  t.it("a badge takes the room that other plugins' text leaves on its line, and stays away without room", function()
    local command = ansible.needs_ansible()
    local tasks = {}
    for _, name in ipairs({ "Lint", "Blame", "Hint", "Long", "Column", "Full", "Under" }) do
      vim.list_extend(tasks, { "- name: " .. name, "  debug:" })
    end
    local root = ansible.project({ ["site.yml"] = ansible.playbook(tasks) })
    ansible.setup({ command = command })
    n.command("edit " .. root .. "/site.yml")
    n.exec_lua([[
      local mark = function(row, column, text, position)
        vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), row, column, {
          virt_text = { { text } },
          virt_text_pos = position,
        })
      end
      mark(5, 0, "no-changed-when", "eol")
      mark(7, 0, "you, 2 days ago", "right_align")
      mark(9, 6, "<hint>", "inline")
      mark(11, 0, ("x"):rep(58), "eol")
      local at_column = function(row, column)
        vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("other"), row, 0, {
          virt_text = { { "COLUMN" } },
          virt_text_win_col = column,
        })
      end
      at_column(13, 74)
      at_column(15, 17)
      at_column(17, 2)
    ]])

    run("ansible #1 site.yml done")

    t.matches("^%- name: Lint no%-changed%-when +ok 1  %d+%.?%d*m?s$", screen.line(6))
    t.matches("^%- name: Blame +ok 1  %d+%.?%d*m?s you, 2 days ago$", screen.line(8))
    t.matches("^%- <hint>name: Hint +ok 1  %d+%.?%d*m?s$", screen.line(10))
    eq("- name: Long " .. ("x"):rep(58), screen.line(12))
    t.matches("^%- name: Column +ok 1  %d+%.?%d*m?s COLUMN$", screen.line(14))
    eq("- name: Full COLUMN", screen.line(16))
    t.matches("^COLUMNme: Under +ok 1  %d+%.?%d*m?s$", screen.line(18))
  end)
end)

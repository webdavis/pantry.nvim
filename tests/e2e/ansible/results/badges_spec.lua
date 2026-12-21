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
end)

local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local failing = function(command)
  local root = ansible.project({
    ["site.yml"] = ansible.playbook({
      "- name: Say hello",
      "  debug:",
      "    msg: hi",
      "- name: Break",
      "  fail:",
      "    msg: broken",
    }),
  })
  ansible.setup({ command = command })
  n.command("edit " .. root .. "/site.yml")
  return root
end

local quickfix = function(what)
  return n.fn.getqflist(vim.tbl_extend("force", { nr = 0, title = 0 }, what or {}))
end

t.describe("ansible failures", function()
  Helpers.new_child()

  t.it("a run's failures go to a new quickfix list, and the user's list stays the current one", function()
    local command = ansible.needs_ansible()
    local root = failing(command)
    n.fn.setqflist({}, " ", { title = "mine", items = { { filename = root .. "/site.yml", lnum = 1, text = "x" } } })

    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml failed")

    eq("mine", quickfix().title)
    local ours = quickfix({ nr = "$", items = 0 })
    eq("Ansible #1 site.yml · failures", ours.title)
    eq({ 9, "localhost: broken" }, { ours.items[1].lnum, ours.items[1].text })
    eq(1, n.fn.winnr("$"))
  end)

  t.it("a full quickfix stack keeps the user's list current", function()
    local command = ansible.needs_ansible()
    failing(command)
    for index = 1, 10 do
      n.fn.setqflist({}, " ", { title = "user " .. index })
    end

    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml failed")

    eq("user 10", quickfix().title)
  end)

  t.it("q in the window :Ansible failures opens closes it", function()
    local command = ansible.needs_ansible()
    failing(command)
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml failed")
    n.command("Ansible failures")

    Helpers.type_keys("q")

    eq({ 1, "" }, { n.fn.winnr("$"), n.fn.reg_recording() })
  end)

  t.it("q in the failures' window goes back to the file when it is the only window", function()
    local command = ansible.needs_ansible()
    failing(command)
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml failed")
    n.command("Ansible failures")
    n.command("only")

    Helpers.type_keys("q")

    eq({ 1, "site.yml" }, { n.fn.winnr("$"), n.fn.expand("%:t") })
  end)

  t.it("q goes back to the file when the failures were opened again from their own window", function()
    local command = ansible.needs_ansible()
    failing(command)
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml failed")
    n.command("Ansible failures")
    n.command("Ansible failures")
    n.command("only")

    Helpers.type_keys("q")

    eq({ 1, "site.yml" }, { n.fn.winnr("$"), n.fn.expand("%:t") })
  end)

  t.it(":Ansible failures makes the run's list current and opens it", function()
    local command = ansible.needs_ansible()
    failing(command)
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml failed")

    n.command("Ansible failures")

    eq({ "Ansible #1 site.yml · failures", "quickfix" }, { quickfix().title, n.eval("&buftype") })
  end)

  t.it(":Ansible failures says so when the run has none", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ command = { "true" } })
    n.command("edit " .. root .. "/site.yml")
    n.command("Ansible run")
    ansible.wait_notice("ansible #1 site.yml done")

    n.command("Ansible failures")

    eq("ansible: #1 site.yml has no failures to list.", ansible.notices()[2])
  end)
end)

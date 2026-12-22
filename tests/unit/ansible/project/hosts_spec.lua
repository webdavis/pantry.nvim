local t = require("test.testutil")
local hosts = require("pantry.ansible.project.present.hosts")
local inventory = require("pantry.ansible.project.core.inventory")
local ssh = require("pantry.ansible.project.core.ssh")
local text = require("pantry.ansible.present.text")
local eq = t.eq

local plain = function(lines)
  return vim.tbl_map(function(line)
    return type(line) == "string" and line or text.plain(line)
  end, lines)
end

local ANSWER = {
  ok = true,
  value = { hosts = { "bob", "mouse" }, members = { bob = { "admin" }, mouse = { "admin", "web" } } },
}

t.describe("ansible host picker", function()
  t.it("a wide picker shows each host with its groups, a narrow one only the hosts, and both say what for", function()
    local wide, narrow = hosts.view(ANSWER, 76, "ssh"), hosts.view(ANSWER, 43, "evaluate")

    eq({ " Hosts to open ssh to · 2 hosts ", { " bob     admin", " mouse   admin, web" }, { "bob", "mouse" } }, {
      wide.title,
      plain(wide.body),
      wide.rows,
    })
    eq({ { " bob", " mouse" }, " j/k move   / find   Enter evaluate   q close " }, {
      plain(narrow.body),
      text.plain(narrow.legend),
    })
    eq(" Hosts to render for · 2 hosts ", hosts.view(ANSWER, 76, "preview").title)
  end)

  t.it("while the inventory is read, and when it cannot be, the picker says so and offers no host", function()
    local reading = hosts.view(nil, 76, "ssh")
    local failed = hosts.view({ ok = false, problem = "Unable to parse inventory" }, 76, "ssh")

    eq({ { " Reading the inventory…" }, {} }, { plain(reading.body), reading.rows })
    eq({ " Ansible could not read the inventory:", " Unable to parse inventory" }, plain(failed.body))
  end)

  t.it("the picker starts on a host the play targets, and offers localhost when the inventory has no hosts", function()
    local found = { hosts = { "app1", "db1" }, groups = { "db" }, members = { app1 = {}, db1 = { "db" } } }

    local _, in_play = inventory.offer(found, "db", "app1")
    local _, kept = inventory.offer(found, "all", "app1")
    local _, alone = inventory.offer(found, nil, "app1")
    local empty, first = inventory.offer({ hosts = {}, groups = {}, members = {} }, "localhost", nil)
    local _, listed_first = inventory.offer({ hosts = { "web2", "app1" }, groups = {}, members = {} }, "all", nil)

    eq({ 2, 1, 1, { "localhost" }, 1, 1 }, { in_play, kept, alone, empty.hosts, first, listed_first })
  end)

  t.it("ssh reaches the host's address with its user, port and key", function()
    eq({
      { "ssh", "-p", "2222", "-i", "~/.ssh/lab", "deploy@10.0.0.5" },
      { "ssh", "mouse" },
      { "ssh", "mouse" },
    }, {
      ssh.argv("bob", { "10.0.0.5", "deploy", 2222, "~/.ssh/lab" }),
      ssh.argv("mouse", { "mouse", "", "", "" }),
      ssh.argv("mouse", nil),
    })
  end)
end)

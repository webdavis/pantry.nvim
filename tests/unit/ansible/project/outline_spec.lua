local t = require("test.testutil")
local outline = require("pantry.ansible.project.core.outline")
local view = require("pantry.ansible.project.present.outline")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local SITE = table.concat({
  "- import_playbook: check.yml",
  "- name: Configure",
  "  hosts: admin",
  "  roles:",
  "    - security",
  "  tasks:",
  "    - import_tasks: tasks/users.yml",
  "    - include_tasks: tasks/{{ os }}.yml",
  "    - block:",
  "        - name: Try",
  "          command: /bin/true",
  "      rescue:",
  "        - name: Recover",
  "          debug: msg=sorry",
  "    - name: Only on Debian",
  "      apt: name=x",
  "      when: ansible_os_family == 'Debian'",
}, "\n")

local FILES = {
  ["site.yml"] = SITE,
  ["check.yml"] = "- name: Check\n  hosts: all\n  gather_facts: false\n  tasks:\n    - name: Ping\n      ping:\n",
  ["tasks/users.yml"] = "- name: Add users\n  user: name=bob\n",
  ["roles/base/tasks/main.yml"] = "- name: Base task\n  debug: msg=base\n",
  ["roles/security/meta/main.yml"] = "dependencies:\n  - base\n",
  ["roles/security/tasks/main.yml"] = "- name: Install fail2ban\n  package: name=fail2ban\n",
}

local plan = function(rows)
  return vim.tbl_map(function(row)
    local labels = #(row.labels or {}) > 0 and (" (" .. table.concat(row.labels, ", ") .. ")") or ""
    local where = row.path and row.row and (" " .. row.path:sub(#p.ROOT + 2) .. ":" .. (row.row + 1)) or ""
    return row.kind .. " " .. row.text .. labels .. where
  end, rows)
end

t.describe("ansible outline", function()
  t.before_each(p.needs_yaml)

  t.it("a playbook is the flat list of tasks across static imports, with runtime includes shown as such", function()
    local idx = p.index(FILES)

    local rows = outline.rows(idx, p.path("site.yml"))

    eq({
      "play Check check.yml:1",
      "task Ping check.yml:5",
      "play Configure site.yml:2",
      "automatic Gathering Facts",
      "task base : Base task roles/base/tasks/main.yml:1",
      "task security : Install fail2ban roles/security/tasks/main.yml:1",
      "task Add users tasks/users.yml:1",
      "runtime runtime include tasks/{{ os }}.yml site.yml:8",
      "task Try site.yml:10",
      "task Recover (rescue) site.yml:13",
      "task Only on Debian (conditional) site.yml:15",
    }, plan(rows))
  end)

  t.it("the main tasks file of a role outlines the role with its dependencies", function()
    local idx = p.index(FILES)

    local rows = outline.rows(idx, p.path("roles/security/tasks/main.yml"))

    eq({
      "task base : Base task roles/base/tasks/main.yml:1",
      "task security : Install fail2ban roles/security/tasks/main.yml:1",
    }, plan(rows))
  end)

  t.it("a wide outline puts each task's file and line on the right, a narrow one leaves it out", function()
    local rows = {
      { kind = "play", text = "Configure", path = p.path("site.yml"), row = 1 },
      { kind = "automatic", text = "Gathering Facts" },
      { kind = "task", text = "Recover", labels = { "rescue" }, path = p.path("site.yml"), row = 12 },
    }

    local wide, narrow = view.view("site.yml", rows, 60), view.view("site.yml", rows, 43)

    local plain = function(body)
      return vim.tbl_map(require("pantry.ansible.present.text").plain, body)
    end
    eq({
      " Configure",
      "   Gathering Facts                                automatic ",
      "   Recover  (rescue)                            site.yml:13 ",
    }, plain(wide.body))
    eq({ " Configure", "   Gathering Facts  (automatic)", "   Recover  (rescue)" }, plain(narrow.body))
    eq({ " Configure", "PantryAnsibleHeading" }, wide.body[1][1])
    eq(rows[3], narrow.rows[3])
  end)
end)

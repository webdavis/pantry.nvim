local t = require("test.testutil")
local complete = require("pantry.ansible.project.core.complete")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local PROJECT = {
  ["site.yml"] = table.concat({
    "- hosts: all",
    "  handlers:",
    "    - name: restart web",
    "      listen: web changed",
    '      command: "true"',
    "    - name: reload cache",
    '      command: "true"',
  }, "\n"),
}

local offered = function(lines, files)
  local row = #lines - 1
  local col = #lines[#lines]
  local found = complete.at(p.index(files or PROJECT), lines, row, col)
  if not found then
    return nil
  end
  return {
    found.col,
    vim.tbl_map(function(item)
      return item.word .. " " .. item.menu
    end, found.items),
  }
end

t.describe("ansible completion", function()
  t.before_each(p.needs_yaml)

  t.it("after notify, a handler name or listen topic, on the key's line or in its list", function()
    local inline = offered({ "- name: Install", "  notify: re" })
    local listed = offered({ "- name: Install", "  notify:", "    - " })
    local flow = offered({ "- name: Install", "  notify: [reload cache, web" })

    eq({
      { 10, { "reload cache handler", "restart web handler" } },
      { 6, { "reload cache handler", "restart web handler", "web changed handler" } },
      { 25, { "web changed handler" } },
    }, { inline, listed, flow })
  end)

  t.it("a role name in a roles list, after role:, as an include_role name, and in meta dependencies", function()
    local files =
      { ["roles/web/tasks/main.yml"] = "- debug: msg=web\n", ["roles/db/tasks/main.yml"] = "- debug: msg=db\n" }

    local found = {
      offered({ "- hosts: all", "  roles:", "    - w" }, files),
      offered({ "  roles:", "    - role: " }, files),
      offered({ "- ansible.builtin.include_role:", "    name: d" }, files),
      offered({ "dependencies:", "  - " }, files),
    }

    eq({
      { 6, { "web role" } },
      { 12, { "db role", "web role" } },
      { 10, { "db role" } },
      { 4, { "db role", "web role" } },
    }, found)
  end)

  t.it("a tag of the project, or always or never, after tags: and in its lists", function()
    local files = { ["site.yml"] = "- hosts: all\n  tasks:\n    - debug: msg=hi\n      tags: [install, config]\n" }

    local found = {
      offered({ "- debug: msg=hi", "  tags: in" }, files),
      offered({ "- debug: msg=hi", "  tags: [config, " }, files),
      offered({ "- debug: msg=hi", "  tags:", "    - n" }, files),
    }

    eq({
      { 8, { "install tag" } },
      { 17, { "always tag", "config tag", "install tag", "never tag" } },
      { 6, { "never tag" } },
    }, found)
  end)

  t.it("after hosts:, a host or group of the inventory, also after a : ! or & of a pattern", function()
    local files = { ["hosts.ini"] = "[web]\nweb1\nbob\n[db]\ndb1\n" }

    local found = {
      offered({ "- hosts: w" }, files),
      offered({ "- hosts: web:!b" }, files),
      offered({ '- hosts: "db:&' }, files),
    }

    eq({
      { 9, { "web group", "web1 host" } },
      { 14, { "bob host" } },
      { 14, { "all group", "bob host", "db group", "db1 host", "web group", "web1 host" } },
    }, found)
  end)

  t.it("the hosts Ansible listed for a dynamic inventory complete too", function()
    local idx = p.index({})

    local found = complete.at(idx, { "- hosts: e" }, 0, 10, { hosts = { "ec2-1" }, groups = { "aws_ec2" } })

    eq({ { word = "ec2-1", menu = "host" } }, found.items)
  end)

  t.it("a variable of the project or a magic one inside {{ and after when: or that:", function()
    local files = { ["group_vars/all.yml"] = "port: 22\nplays: 1\n" }

    local found = {
      offered({ '- debug: msg="{{ inventory_hostname }} {{ po' }, files),
      offered({ "- debug: msg=hi", "  when: pl" }, files),
      offered({ "- assert:", "    that:", "      - port > 0 and play_h" }, files),
      offered({ '- debug: msg="{{ port }} po' }, files),
    }

    eq({
      { 42, { "port variable" } },
      { 8, { "play_hosts variable", "playbook_dir variable", "plays variable" } },
      { 21, { "play_hosts variable" } },
      nil,
    }, found)
  end)

  t.it("a line with no key it knows offers nothing", function()
    eq(nil, offered({ "- name: Install", "  debug: msg=hi" }))
  end)
end)

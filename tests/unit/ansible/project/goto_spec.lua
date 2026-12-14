local t = require("test.testutil")
local lookup = require("pantry.ansible.project.core.lookup")
local messages = require("pantry.ansible.project.present.messages")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local targets_at = function(files, name, row, col, opts)
  local idx = p.index(files, opts)
  return p.where((lookup.targets(idx, p.path(name), row, col)))
end

t.describe("ansible gf", function()
  t.before_each(p.needs_yaml)

  t.it("include_tasks in a role goes to the role's tasks file from anywhere on the line", function()
    local files = {
      ["roles/web/tasks/main.yml"] = "- name: Install\n  include_tasks: install.yml\n",
      ["roles/web/tasks/install.yml"] = "- debug: msg=hi\n",
      ["install.yml"] = "- debug: msg=other\n",
    }

    local found = targets_at(files, "roles/web/tasks/main.yml", 1, 0)

    eq({ "roles/web/tasks/install.yml:1" }, found)
  end)

  t.it("a template src in a role is found in the role's templates folder before the playbook's", function()
    local files = {
      ["roles/web/tasks/main.yml"] = "- template:\n    src: site.conf.j2\n    dest: /etc/site.conf\n",
      ["roles/web/templates/site.conf.j2"] = "x",
      ["templates/site.conf.j2"] = "y",
    }

    local found = targets_at(files, "roles/web/tasks/main.yml", 1, 4)

    eq({ "roles/web/templates/site.conf.j2:1" }, found)
  end)

  t.it("a playbook's copy src free-form is found in the files folder beside it", function()
    local files = {
      ["site.yml"] = "- hosts: all\n  tasks:\n    - copy: src=motd dest=/etc/motd\n",
      ["files/motd"] = "hello",
    }

    local found = targets_at(files, "site.yml", 2, 20)

    eq({ "files/motd:1" }, found)
  end)

  t.it(
    "a name built with Jinja says it depends on a variable, and a loop or magic variable that Ansible sets it",
    function()
      local files = {
        ["site.yml"] = table.concat({
          "- hosts: all",
          "  tasks:",
          '    - include_tasks: "tasks/{{ owner }}.yml"',
          '    - debug: msg="{{ item }} {{ inventory_hostname }}"',
          "      loop: [1]",
        }, "\n"),
      }
      local idx = p.index(files)
      local said = function(row, col)
        return messages.missing((lookup.targets(idx, p.path("site.yml"), row, col))[1])
      end

      eq({
        "ansible: tasks/{{ owner }}.yml depends on a variable, so Ansible finds it only when the play runs",
        "ansible: item is set by Ansible at run time",
        "ansible: inventory_hostname is set by Ansible at run time",
      }, { said(2, 6), said(3, 22), said(3, 34) })
    end
  )

  t.it("an import_role with tasks_from goes to that tasks file of the role", function()
    local files = {
      ["site.yml"] = "- hosts: all\n  tasks:\n    - import_role: {name: web, tasks_from: extra}\n",
      ["roles/web/tasks/main.yml"] = "- debug: msg=hi\n",
      ["roles/web/tasks/extra.yml"] = "- debug: msg=extra\n",
    }

    local found = targets_at(files, "site.yml", 2, 27)

    eq({ "roles/web/tasks/extra.yml:1" }, found)
  end)

  t.it("a role is found in the roles folder beside the playbook before roles_path", function()
    local files = {
      ["site.yml"] = "- hosts: all\n  roles:\n    - role: web\n",
      ["roles/web/tasks/main.yml"] = "- debug: msg=hi\n",
      ["/home/.ansible/roles/web/tasks/main.yml"] = "- debug: msg=galaxy\n",
    }

    local found = targets_at(files, "site.yml", 2, 4)

    eq({ "roles/web/tasks/main.yml:1" }, found)
  end)

  t.it("import_playbook and vars_files go to the files they name", function()
    local files = {
      ["site.yml"] = "- import_playbook: web.yml\n- hosts: all\n  vars_files:\n    - vars/common.yml\n",
      ["web.yml"] = "- hosts: web\n",
      ["vars/common.yml"] = "a: 1\n",
    }

    local found = { targets_at(files, "site.yml", 0, 2), targets_at(files, "site.yml", 3, 6) }

    eq({ { "web.yml:1" }, { "vars/common.yml:1" } }, found)
  end)

  t.it("notify goes to every handler that has the name or listens to it", function()
    local files = {
      ["roles/web/tasks/main.yml"] = "- copy: src=a dest=/a\n  notify: restart web\n",
      ["roles/web/handlers/main.yml"] = "- name: restart web\n  service: name=web state=restarted\n",
      ["handlers/all.yml"] = "- name: Reload all\n  listen: restart web\n  debug: msg=hi\n",
    }

    local found = targets_at(files, "roles/web/tasks/main.yml", 1, 2)

    eq({ "handlers/all.yml:1", "roles/web/handlers/main.yml:1" }, found)
  end)

  t.it("a variable goes to its definitions, the highest precedence first", function()
    local files = {
      ["site.yml"] = '- hosts: all\n  vars:\n    port: 80\n  tasks:\n    - debug: msg="{{ port }}"\n',
      ["roles/web/defaults/main.yml"] = "port: 8080\n",
      ["group_vars/all.yml"] = "port: 81\n",
    }

    local found = targets_at(files, "site.yml", 4, 23)

    eq({ "site.yml:3", "group_vars/all.yml:1", "roles/web/defaults/main.yml:1" }, found)
  end)

  t.it("a file found nowhere is missing, with every place Ansible looks", function()
    local files = { ["roles/web/tasks/main.yml"] = "- import_tasks: nowhere.yml\n" }
    local idx = p.index(files)

    local found = lookup.targets(idx, p.path("roles/web/tasks/main.yml"), 0, 3)

    eq({ p.path("roles/web/tasks/nowhere.yml"), p.path("roles/web/nowhere.yml") }, found[1].missing.ref.candidates)
  end)

  t.it("a line that names nothing has no target", function()
    local files = { ["site.yml"] = "- hosts: all\n  gather_facts: false\n" }

    local found = targets_at(files, "site.yml", 1, 4)

    eq({}, found)
  end)
end)

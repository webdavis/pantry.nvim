local t = require("test.testutil")
local lookup = require("pantry.ansible.project.core.lookup")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local uses_at = function(files, name, row, col)
  local idx = p.index(files)
  local what = lookup.subject(idx, p.path(name), row, col)
  return p.where(lookup.uses(idx, what))
end

t.describe("ansible uses", function()
  t.before_each(p.needs_yaml)

  t.it("a role is used in roles lists, include_role, import_role and dependencies", function()
    local files = {
      ["site.yml"] = "- hosts: all\n  roles:\n    - web\n  tasks:\n    - include_role:\n        name: web\n",
      ["roles/app/meta/main.yml"] = "dependencies:\n  - role: web\n",
      ["roles/app/tasks/main.yml"] = "- import_role: name=web\n- import_role: name=db\n",
    }

    local found = uses_at(files, "site.yml", 2, 6)

    eq({ "roles/app/meta/main.yml:2", "roles/app/tasks/main.yml:1", "site.yml:3", "site.yml:6" }, found)
  end)

  t.it("a handler is used by each notify of its name or of a name it listens to", function()
    local files = {
      ["roles/web/handlers/main.yml"] = "- name: restart web\n  listen: web changed\n  service: name=web\n",
      ["roles/web/tasks/main.yml"] = "- copy: src=a dest=/a\n  notify: restart web\n- copy: src=b dest=/b\n  notify:\n    - web changed\n",
    }

    local found = uses_at(files, "roles/web/handlers/main.yml", 0, 10)

    eq({ "roles/web/tasks/main.yml:2", "roles/web/tasks/main.yml:5" }, found)
  end)

  t.it("a variable is used in Jinja in YAML, in when, and in templates", function()
    local files = {
      ["group_vars/all.yml"] = "port: 80\n",
      ["site.yml"] = '- hosts: all\n  tasks:\n    - debug: msg="{{ port }}"\n      when: port > 10\n',
      ["templates/site.conf.j2"] = "listen {{ port }};\n",
    }

    local found = uses_at(files, "group_vars/all.yml", 0, 1)

    eq({ "site.yml:3", "site.yml:4", "templates/site.conf.j2:1" }, found)
  end)

  t.it("in a template, the uses are the tasks that render it", function()
    local files = {
      ["roles/web/templates/site.conf.j2"] = "listen 80;\n",
      ["roles/web/tasks/main.yml"] = "- template: src=site.conf.j2 dest=/etc/site.conf\n",
      ["roles/web/tasks/other.yml"] = "- template:\n    src: site.conf.j2\n    dest: /tmp/x\n",
    }

    local found = uses_at(files, "roles/web/templates/site.conf.j2", 0, 0)

    eq({ "roles/web/tasks/main.yml:1", "roles/web/tasks/other.yml:2" }, found)
  end)
end)

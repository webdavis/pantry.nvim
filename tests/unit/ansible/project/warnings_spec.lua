local t = require("test.testutil")
local warnings = require("pantry.ansible.project.core.warnings")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local warned = function(files, name, opts)
  local found = warnings.find(p.index(files, opts), p.path(name))
  return vim.tbl_map(function(warning)
    return ("%d:%d %s %s"):format(warning.row + 1, warning.col, warning.kind, warning.name)
  end, found)
end

t.describe("ansible warnings", function()
  t.before_each(p.needs_yaml)

  t.it("a notify that names no handler is a warning, and a notify built from a variable is not", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  vars:",
        "    h: reload",
        "  tasks:",
        '    - command: "true"',
        "      notify:",
        "        - restart web",
        '        - "{{ h }}"',
        "        - reload",
        "  handlers:",
        "    - name: reload",
        '      command: "true"',
      }, "\n"),
    }

    local found = warned(files, "site.yml")

    eq({ "7:10 no_handler restart web" }, found)
  end)

  t.it("a role, tasks file or template found nowhere is a warning, unless built from a variable or optional", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  vars:",
        "    picked: web",
        "  roles:",
        "    - web",
        "    - gone",
        '    - "{{ picked }}"',
        "    - acme.tools.setup",
        "  tasks:",
        "    - include_tasks: nowhere.yml",
        '    - include_tasks: "{{ picked }}.yml"',
        "    - template: src=absent.conf.j2 dest=/etc/absent.conf",
        "    - template: src=present.conf.j2 dest=/etc/present.conf",
        "    - file: src=/etc/a dest=/etc/b state=link",
        "    - copy: src=/etc/motd dest=/etc/motd remote_src=yes",
        "- import_playbook: acme.tools.site",
        "- import_playbook: missing.yml",
      }, "\n"),
      ["roles/web/tasks/main.yml"] = '- command: "true"\n',
      ["templates/present.conf.j2"] = "x",
    }

    local found = warned(files, "site.yml")

    eq({
      "6:6 no_role gone",
      "10:21 no_file nowhere.yml",
      "12:16 no_template absent.conf.j2",
      "17:19 no_file missing.yml",
    }, found)
  end)

  t.it("a notify finds its handler by listen topic, as role : name, and in a file the handlers import", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  roles: [web]",
        "  tasks:",
        '    - command: "true"',
        "      notify: [web restarted, 'web : reload web', flush caches]",
        "  handlers:",
        "    - import_tasks: more_handlers.yml",
      }, "\n"),
      ["more_handlers.yml"] = '- name: flush caches\n  command: "true"\n',
      ["roles/web/handlers/main.yml"] = '- name: reload web\n  listen: web restarted\n  command: "true"\n',
    }

    local found = warned(files, "site.yml")

    eq({}, found)
  end)
end)

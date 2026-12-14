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

  t.it("a variable defined nowhere is a warning, in a playbook and in a template", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  tasks:",
        '    - debug: msg="{{ missing_one }}"',
        "      when: missing_two",
      }, "\n"),
      ["templates/motd.j2"] = "Welcome to {{ template_host }}, {{ missing_three }}",
    }

    local found = { warned(files, "site.yml"), warned(files, "templates/motd.j2") }

    eq({ { "3:21 undefined missing_one", "4:12 undefined missing_two" }, { "1:35 undefined missing_three" } }, found)
  end)

  t.it("a variable from facts, register, set_fact, a loop, vars_prompt, the inventory or Jinja is defined", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  vars_prompt:",
        "    - name: answer",
        "      prompt: Answer?",
        "  tasks:",
        "    - command: echo {{ ansible_hostname }} {{ inventory_hostname }} {{ answer }} {{ host_port }}",
        "      register: out",
        "    - set_fact: seen=yes",
        "    - set_fact:",
        '        later: "{{ out.stdout }}"',
        '    - debug: msg="{{ item }} {{ seen }} {{ later }} {{ hostvars[inventory_hostname].foo }}"',
        "      loop: [1]",
        '    - debug: msg="{{ pkg }} {{ idx }}"',
        '      loop: "{{ packages }}"',
        "      loop_control:",
        "        loop_var: pkg",
        "        index_var: idx",
        '    - debug: msg="{% set x = 1 %}{{ x }} {{ playbook_dir }}"',
      }, "\n"),
      ["hosts.ini"] = "[web]\nbob host_port=22\n[web:vars]\npackages=[]\n",
    }

    local found = warned(files, "site.yml")

    eq({}, found)
  end)

  t.it(
    "a variable given a default, checked as defined or marked mandatory anywhere may come from extra vars",
    function()
      local files = {
        ["site.yml"] = table.concat({
          "- hosts: all",
          "  tasks:",
          "    - assert:",
          "        that: release is defined",
          '    - debug: msg="{{ release }} {{ build | mandatory }} {{ build }} {{ maybe | default(1) }}"',
        }, "\n"),
      }

      local found = warned(files, "site.yml")

      eq({}, found)
    end
  )

  t.it(
    "a vault_ variable may hide in a vault file, and with a dynamic inventory any variable may come from it",
    function()
      local vaulted = {
        ["site.yml"] = '- hosts: all\n  tasks:\n    - debug: msg="{{ vault_db_password }} {{ db_user }}"\n',
        ["group_vars/all/vault.yml"] = "$ANSIBLE_VAULT;1.1;AES256\n6638",
      }
      local dynamic = {
        ["site.yml"] = '- hosts: all\n  tasks:\n    - debug: msg="{{ ec2_tag_role }}"\n',
        ["aws_ec2.yml"] = "plugin: amazon.aws.aws_ec2\n",
      }

      local found = { warned(vaulted, "site.yml"), warned(dynamic, "site.yml", { inventory = { "aws_ec2.yml" } }) }

      eq({ { "3:45 undefined db_user" }, {} }, found)
    end
  )

  t.it("a handler that no task notifies, by name or topic, is a warning", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  roles: [web]",
        "  tasks:",
        '    - command: "true"',
        "      notify: [reload, web restarted, 'web : flush']",
        "  handlers:",
        "    - name: reload",
        '      command: "true"',
        "    - name: unused",
        '      command: "true"',
      }, "\n"),
      ["roles/web/handlers/main.yml"] = table.concat({
        "- name: restart web",
        "  listen: web restarted",
        '  command: "true"',
        "- name: flush",
        '  command: "true"',
        "- name: forgotten",
        '  command: "true"',
      }, "\n"),
    }

    local found = { warned(files, "site.yml"), warned(files, "roles/web/handlers/main.yml") }

    eq({ { "9:6 unnotified unused" }, { "6:2 unnotified forgotten" } }, found)
  end)

  t.it("when a notify is built from a variable, any handler may be the one it names", function()
    local files = {
      ["site.yml"] = table.concat({
        "- hosts: all",
        "  vars:",
        "    which: unused",
        "  tasks:",
        '    - command: "true"',
        '      notify: "{{ which }}"',
        "  handlers:",
        "    - name: unused",
        '      command: "true"',
      }, "\n"),
    }

    local found = warned(files, "site.yml")

    eq({}, found)
  end)
end)

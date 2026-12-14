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

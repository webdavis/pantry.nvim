local t = require("test.testutil")
local hover = require("pantry.ansible.project.present.hover")
local lookup = require("pantry.ansible.project.core.lookup")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local at = function(files, name, row, col)
  local idx = p.index(files)
  return idx, lookup.at(idx, p.path(name), row, col)
end

t.describe("ansible K on a line that names something", function()
  t.before_each(p.needs_yaml)

  t.it("a file shows its path and its first lines", function()
    local _, what = at({
      ["site.yml"] = "- import_playbook: web.yml\n",
      ["web.yml"] = "- hosts: web\n",
    }, "site.yml", 0, 0)

    local lines = hover.file(p.ROOT, what.ref, { lines = { "- hosts: web" } })

    eq({ "**web.yml**", "```yaml", "- hosts: web", "```" }, lines)
  end)

  t.it("a file that is missing lists the places Ansible looks", function()
    local _, what =
      at({ ["roles/web/tasks/main.yml"] = "- import_tasks: gone.yml\n" }, "roles/web/tasks/main.yml", 0, 0)

    local lines = hover.file(p.ROOT, what.ref)

    eq({
      "**gone.yml** is not found. Ansible looks in:",
      "- roles/web/tasks/gone.yml",
      "- roles/web/gone.yml",
    }, lines)
  end)

  t.it("a file named with Jinja says it depends on a variable", function()
    local _, what =
      at({ ["site.yml"] = '- hosts: all\n  tasks:\n    - template:\n        src: "{{ tpl }}"\n' }, "site.yml", 3, 14)

    local lines = hover.file(p.ROOT, what.ref)

    eq({ "**{{ tpl }}** depends on a variable, so Ansible finds it only when the play runs." }, lines)
  end)

  t.it("an encrypted file says so and shows none of its text", function()
    local _, what =
      at({ ["site.yml"] = "- hosts: all\n  vars_files: [secret.yml]\n", ["secret.yml"] = "a: 1" }, "site.yml", 1, 16)

    local lines = hover.file(p.ROOT, what.ref, { lines = { "$ANSIBLE_VAULT;1.1;AES256", "6162" } })

    eq({ "**secret.yml**", "Encrypted with Ansible Vault." }, lines)
  end)

  t.it("a role shows its description, task files and defaults", function()
    local idx, what = at({
      ["site.yml"] = "- hosts: all\n  roles: [web]\n",
      ["roles/web/tasks/main.yml"] = "- debug: msg=hi\n",
      ["roles/web/tasks/install.yml"] = "- debug: msg=hi\n",
      ["roles/web/defaults/main.yml"] = "port: 80\nuser: www\n",
      ["roles/web/meta/main.yml"] = "galaxy_info:\n  description: Serves the site\n",
    }, "site.yml", 1, 10)

    local lines = hover.role(p.ROOT, what.ref, lookup.role_info(idx, what.ref.found))

    eq({
      "**role web**  roles/web",
      "Serves the site",
      "Task files: install.yml, main.yml",
      "Defaults: port, user",
    }, lines)
  end)

  t.it("a notify shows each handler's place and its lines", function()
    local handlers = "- name: restart web\n  service: name=web state=restarted\n- name: other\n  debug: msg=x\n"
    local idx, what = at({
      ["roles/web/tasks/main.yml"] = "- copy: src=a dest=/a\n  notify: restart web\n",
      ["roles/web/handlers/main.yml"] = handlers,
    }, "roles/web/tasks/main.yml", 1, 12)

    local lines = hover.handlers(p.ROOT, what.name, lookup.handlers(idx, what.name), function()
      return vim.split(handlers, "\n")
    end)

    eq({
      "**handler restart web**",
      "roles/web/handlers/main.yml:1",
      "```yaml",
      "- name: restart web",
      "  service: name=web state=restarted",
      "```",
    }, lines)
  end)
end)

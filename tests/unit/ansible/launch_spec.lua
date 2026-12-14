local t = require("test.testutil")
local launch = require("pantry.ansible.core.launch")
local eq = t.eq

t.describe("ansible launch", function()
  t.it("a run passes the playbook to ansible-playbook", function()
    local argv = launch.argv({ "uv", "run", "ansible-playbook" }, "/lab/site.yml", "run")

    eq({ "uv", "run", "ansible-playbook", "/lab/site.yml" }, argv)
  end)

  t.it("a dry run adds --check and --diff", function()
    local argv = launch.argv({ "ansible-playbook" }, "/lab/site.yml", "check")

    eq({ "ansible-playbook", "/lab/site.yml", "--check", "--diff" }, argv)
  end)

  t.it("a role runs from a playbook that plays only that role on the chosen hosts", function()
    local role = { kind = "role", path = "/lab/roles/web", name = "web" }

    local lines = launch.role_playbook(role, "admin:!bob")

    eq({
      '- name: "Role web"',
      '  hosts: "admin:!bob"',
      "  roles:",
      '    - role: "web"',
    }, lines)
  end)

  t.it("chosen tasks of a role run alone, without fact gathering", function()
    local role = { kind = "role", path = "/lab/roles/web", name = "web" }

    local lines = launch.role_playbook(role, "lab", ".pantry-task-1.yml")

    eq({
      '- name: "Chosen tasks of role web"',
      '  hosts: "lab"',
      "  gather_facts: false",
      "  tasks:",
      "    - ansible.builtin.import_role:",
      '        name: "web"',
      '        tasks_from: ".pantry-task-1.yml"',
    }, lines)
  end)

  t.it("a role's playbook sits beside its roles folder, so the vars beside the playbooks load", function()
    local role = { kind = "role", path = "/lab/roles/web", name = "web" }

    local path = launch.role_playbook_path(role, 7)

    eq("/lab/.pantry-role-7.yml", path)
  end)

  t.it("the jar's callback comes first and the project's own callback folders stay", function()
    local cfg =
      { "[defaults]", "inventory = hosts.ini", "callback_plugins = plugins/callback:/opt/cb", "[ssh_connection]" }

    local path = launch.callback_plugins("/jar/callback", { root = "/lab", cfg = cfg })

    eq("/jar/callback:/lab/plugins/callback:/opt/cb", path)
  end)

  t.it("ANSIBLE_CALLBACK_PLUGINS in the environment wins over ansible.cfg", function()
    local cfg = { "[defaults]", "callback_plugins = /opt/cb" }

    local path = launch.callback_plugins("/jar/callback", { root = "/lab", cfg = cfg, env = "/home/me/cb" })

    eq("/jar/callback:/home/me/cb", path)
  end)

  t.it("without either, Ansible's default callback folders stay", function()
    local path = launch.callback_plugins("/jar/callback", { root = "/lab", cfg = {} })

    eq("/jar/callback:~/.ansible/plugins/callback:/usr/share/ansible/plugins/callback", path)
  end)
end)

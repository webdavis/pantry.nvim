local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "keeps role templates plain", "ops/roles/web/templates/sub/playbook.yaml", "yaml" },
  { "names role tasks before Compose", "roles/web/tasks/compose.yml", "ansible.tasks" },
  { "names nested role tasks", "infra/roles/web/tasks/sub/setup.yaml", "ansible.tasks" },
  { "names nested role handlers", "roles/web/handlers/sub/restart.yml", "ansible.handlers" },
  { "names role variables", "roles/web/vars/main.yaml", "ansible.vars" },
  { "names role defaults", "roles/web/defaults/main.yml", "ansible.vars" },
  { "names group variables", "envs/prod/group_vars/web/vault.yaml", "ansible.vars" },
  { "names host variables", "host_vars/web.yml", "ansible.vars" },
  { "names the main role metadata file", "roles/web/meta/main.yaml", "ansible.meta" },
  { "does not name arbitrary role metadata", "roles/web/meta/extra.yml" },
  { "names a file in a playbooks directory", "infra/playbooks/site.yml", "ansible.playbook" },
  { "does not extend the playbooks path past one directory", "playbooks/samples/site.yml" },
  { "names files with playbook in the basename", "ops/site-playbook-prod.yaml", "ansible.playbook" },
  { "names a file in a rulebooks directory", "infra/rulebooks/on-event.yml", "ansible.rulebook" },
  { "names the root galaxy.yml", "galaxy.yml", "ansible.galaxy" },
  { "does not name nested galaxy.yml", "examples/galaxy.yml" },
  { "does not name galaxy.yaml", "galaxy.yaml" },
  { "names weak tasks within an Ansible project", "tasks/sub/build.yaml", "ansible.tasks", true },
  { "names weak handlers within an Ansible project", "ops/handlers/restart.yml", "ansible.handlers", true },
  { "does not name nested weak handlers", "handlers/sub/restart.yml", nil, true },
  { "names weak vars within an Ansible project", "ops/vars/sub/main.yaml", "ansible.vars", true },
  { "names weak defaults within an Ansible project", "ops/defaults/main.yml", "ansible.vars", true },
  { "names weak metadata within an Ansible project", "ops/meta/main.yaml", "ansible.meta", true },
  { "names requirements within an Ansible project", "ops/requirements.yml", "ansible.requirements", true },
  { "names root inventory within an Ansible project", "inventory.yml", "ansible.inventory", true },
  { "names root hosts within an Ansible project", "hosts.yaml", "ansible.inventory", true },
  { "names nested inventory directory files", "envs/prod/inventory/sub/web.yml", "ansible.inventory", true },
  { "does not name a nested hosts file outside inventory", "envs/prod/hosts.yaml", nil, true },
  { "does not name weak tasks outside an Ansible project", "tasks/build.yaml" },
  { "does not name weak handlers outside an Ansible project", "handlers/restart.yml" },
  { "does not name weak variables outside an Ansible project", "vars/config.yml" },
  { "does not name weak metadata outside an Ansible project", "meta/main.yml" },
  { "does not name requirements outside an Ansible project", "requirements.yml" },
  { "does not name weak inventory outside an Ansible project", "inventory/web.yml" },
}

t.describe("yamlect built-in Ansible path rules", function()
  for _, case in ipairs(cases) do
    local name, path, expected, ansible_project = unpack(case, 1, 4)
    t.it(name, function()
      local file = { path = path, lines = {}, ansible_project = ansible_project == true }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)

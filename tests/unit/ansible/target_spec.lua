local t = require("test.testutil")
local target = require("pantry.ansible.core.target")
local eq = t.eq

t.describe("ansible target", function()
  t.it("a playbook runs as itself", function()
    local buffer = { path = "/lab/site.yml", type = "ansible.playbook", yamlect = true }

    local found = target.of(buffer)

    eq({ kind = "playbook", path = "/lab/site.yml", name = "site.yml" }, found)
  end)

  t.it("a file of a role runs that role", function()
    local buffer = { path = "/lab/roles/web/tasks/install.yml", type = "ansible.tasks", yamlect = true }

    local found = target.of(buffer)

    eq({ kind = "role", path = "/lab/roles/web", name = "web" }, found)
  end)

  t.it("a role's handlers, vars, meta and templates also run their role", function()
    local paths = {
      { "/lab/roles/web/handlers/main.yml", "ansible.handlers" },
      { "/lab/roles/web/defaults/main.yml", "ansible.vars" },
      { "/lab/roles/web/meta/main.yml", "ansible.meta" },
      { "/lab/roles/web/templates/site.conf.j2", nil },
    }

    local kinds = vim.tbl_map(function(each)
      return target.of({ path = each[1], type = each[2], yamlect = true }).kind
    end, paths)

    eq({ "role", "role", "role", "role" }, kinds)
  end)

  t.it("a task file outside a role cannot run alone", function()
    local buffer = { path = "/lab/tasks/common.yml", type = "ansible.tasks", yamlect = true }

    local found = target.of(buffer)

    eq({ problem = "not_runnable" }, found)
  end)

  t.it("a file yamlect did not name Ansible does not run", function()
    local buffer = { path = "/lab/notes.yml", yamlect = true }

    local found = target.of(buffer)

    eq({ problem = "not_ansible" }, found)
  end)

  t.it("without yamlect no file can be named Ansible", function()
    local buffer = { path = "/lab/site.yml", yamlect = false }

    local found = target.of(buffer)

    eq({ problem = "no_yamlect" }, found)
  end)

  t.it("the jar acts in Ansible files and in Jinja templates inside an Ansible project", function()
    local acts = {
      target.acts_in({ path = "/lab/site.yml", type = "ansible.inventory" }),
      target.acts_in({ path = "/lab/templates/motd.j2", project = true }),
      target.acts_in({ path = "/tmp/motd.j2", project = false }),
      target.acts_in({ path = "/lab/ci.yml", type = "github.workflow" }),
    }

    eq({ true, true, false, false }, acts)
  end)

  t.it("the jar acts in a decrypted vault inside an Ansible project, whatever yamlect named it", function()
    local acts = {
      target.acts_in({ path = "/lab/secrets.yml", vault = true, project = true }),
      target.acts_in({ path = "/lab/secrets.yml", type = "github.workflow", vault = true, project = true }),
      target.acts_in({ path = "/tmp/secrets.yml", vault = true, project = false }),
    }

    eq({ true, true, false }, acts)
  end)
end)

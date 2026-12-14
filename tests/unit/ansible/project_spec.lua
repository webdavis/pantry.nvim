local t = require("test.testutil")
local project = require("pantry.ansible.core.project")
local eq = t.eq

t.describe("ansible project", function()
  t.it("a project with uv.lock runs Ansible through uv", function()
    local facts = { root = "/lab", uv_lock = true, venv = true }

    local argv = project.program("ansible-playbook", facts)

    eq({ "uv", "run", "ansible-playbook" }, argv)
  end)

  t.it("a project with a .venv and no uv.lock runs the Ansible in the .venv", function()
    local facts = { root = "/lab", uv_lock = false, venv = true }

    local argv = project.program("ansible-playbook", facts)

    eq({ "/lab/.venv/bin/ansible-playbook" }, argv)
  end)

  t.it("a project with neither runs the Ansible on PATH", function()
    local facts = { root = "/lab", uv_lock = false, venv = false }

    local argv = project.program("ansible-playbook", facts)

    eq({ "ansible-playbook" }, argv)
  end)

  t.it("a query uses the project's environment as it is and never uv run, which would create or fill it", function()
    local synced = { root = "/lab", uv_lock = true, venv = true }
    local unsynced = { root = "/lab", uv_lock = true, venv = false }
    local plain = { root = "/lab", uv_lock = false, venv = false }

    eq(
      { { "/lab/.venv/bin/ansible-doc" }, nil, { "ansible-doc" } },
      {
        project.query("ansible-doc", synced),
        project.query("ansible-doc", unsynced),
        project.query("ansible-doc", plain),
      }
    )
  end)

  t.it("the command option replaces the Ansible the project would use", function()
    local facts = { root = "/lab", uv_lock = true, venv = true }

    local argv = project.playbook({ "ansible-playbook-wrapper", "--quiet" }, facts)

    eq({ "ansible-playbook-wrapper", "--quiet" }, argv)
  end)

  t.it("without the command option a run uses the project's ansible-playbook", function()
    local facts = { root = "/lab", uv_lock = true, venv = false }

    local argv = project.playbook(nil, facts)

    eq({ "uv", "run", "ansible-playbook" }, argv)
  end)

  t.it("only the changed files inside the project need a save before a run", function()
    local buffers = {
      { buf = 1, name = "/lab/site.yml", modified = true },
      { buf = 2, name = "/lab/roles/web/tasks/main.yml", modified = false },
      { buf = 3, name = "/lab-old/site.yml", modified = true },
      { buf = 4, name = "/notes.md", modified = true },
      { buf = 5, name = "/lab/group_vars/all.yml", modified = true },
    }

    local unsaved = project.unsaved("/lab", buffers)

    eq({ 1, 5 }, unsaved)
  end)

  t.it("another Ansible tool runs the way ansible-playbook runs, and not through a wrapper", function()
    eq({
      { "uvx", "--from", "ansible-core", "ansible-inventory" },
      { "/lab/.venv/bin/ansible-inventory" },
      nil,
    }, {
      project.tool({ "uvx", "--from", "ansible-core", "ansible-playbook" }, "ansible-inventory"),
      project.tool({ "/lab/.venv/bin/ansible-playbook" }, "ansible-inventory"),
      project.tool({ "ansible-playbook-wrapper" }, "ansible-inventory"),
    })
  end)
end)

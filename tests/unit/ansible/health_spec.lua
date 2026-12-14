local t = require("test.testutil")
local health = require("pantry.ansible.present.health")
local eq = t.eq

local make_facts = function(fields)
  return vim.tbl_extend("force", {
    root = "/lab",
    argv = { "uv", "run", "ansible-playbook" },
    found = true,
    yamlect = true,
  }, fields)
end

t.describe("ansible health", function()
  t.it("names the Ansible the project runs", function()
    local lines = health.lines(make_facts({}))

    eq({ { "ok", "/lab runs uv run ansible-playbook" } }, lines)
  end)

  t.it("warns when the project's Ansible is missing", function()
    local lines = health.lines(make_facts({ argv = { "ansible-playbook" }, found = false }))

    eq({
      {
        "warn",
        "/lab runs ansible-playbook, which is not installed. Install ansible-core, or set the command option.",
      },
    }, lines)
  end)

  t.it("warns to run uv sync when the uv project's Ansible does not run", function()
    local lines = health.lines(make_facts({ managed = "uv", runnable = false }))

    eq({
      "warn",
      "/lab runs uv run ansible-playbook, but .venv/bin/ansible-playbook does not run. Run uv sync.",
    }, lines[1])
  end)

  t.it("warns when the project's .venv has no working Ansible", function()
    local lines =
      health.lines(make_facts({ argv = { "/lab/.venv/bin/ansible-playbook" }, managed = "venv", runnable = false }))

    eq({
      "warn",
      "/lab runs /lab/.venv/bin/ansible-playbook, which does not run. Install ansible-core in the .venv again.",
    }, lines[1])
  end)

  t.it("warns that no key attaches without yamlect", function()
    local lines = health.lines(make_facts({ yamlect = false }))

    eq({
      "warn",
      "yamlect is off, so no file is named Ansible. The keys do not attach and :Ansible run refuses.",
    }, lines[2])
  end)
end)

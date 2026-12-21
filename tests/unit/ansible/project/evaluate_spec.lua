local t = require("test.testutil")
local evaluate = require("pantry.ansible.project.core.evaluate")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

local PLAYBOOK = table.concat({
  "- name: Web",
  "  hosts: web",
  "  vars:",
  "    port: 80",
  "    secret: !vault |",
  "      $ANSIBLE_VAULT;1.1;AES256",
  "  vars_files: [vars/common.yml]",
  "  roles:",
  "    - web",
  "  tasks:",
  "    - debug: msg={{ port }}",
}, "\n")

t.describe("ansible evaluation for a host", function()
  t.before_each(p.needs_yaml)

  t.it(
    "in a playbook, the play's vars and vars_files come along unchanged, and only the debug task runs, by its own tag",
    function()
      local idx = p.index({ ["site.yml"] = PLAYBOOK })
      local context = evaluate.context(idx, p.path("site.yml"), 10)
      local query = { context = context, host = "bob", expression = "{{ port }}", source = vim.split(PLAYBOOK, "\n") }

      local lines = evaluate.playbook(query, "pantry_1f")

      eq({
        '- hosts: "bob"',
        "  gather_facts: false",
        "  vars:",
        "    port: 80",
        "    secret: !vault |",
        "      $ANSIBLE_VAULT;1.1;AES256",
        "  vars_files: [vars/common.yml]",
        "  tasks:",
        "    - name: pantry",
        "      ansible.builtin.debug:",
        '        msg: "{{ port }}"',
        "      tags: [pantry_1f]",
      }, lines)
      eq({ "x.yml", "--tags", "pantry_1f", "--skip-tags", "always", "--check" }, evaluate.args("x.yml", "pantry_1f"))
    end
  )

  t.it("a line in a play knows the play's hosts pattern, so the picker can start on a host the play targets", function()
    local idx = p.index({ ["site.yml"] = PLAYBOOK })

    eq("web", evaluate.context(idx, p.path("site.yml"), 10).hosts)
  end)

  t.it("the play's roles come along only when a name in the expression is defined by a role", function()
    local idx = p.index({ ["site.yml"] = PLAYBOOK, ["roles/web/defaults/main.yml"] = "web_port: 8080\n" })
    local context = evaluate.context(idx, p.path("site.yml"), 10)
    local query = { context = context, host = "bob", expression = "{{ web_port }}", source = vim.split(PLAYBOOK, "\n") }
    query.roles = evaluate.needs_roles(idx.defs, { web_port = true })

    local lines = evaluate.playbook(query, "pantry_1f")

    eq({ true, false }, { query.roles, evaluate.needs_roles(idx.defs, { port = true }) })
    eq({ "  roles:", "    - web" }, { lines[8], lines[9] })
  end)

  t.it(
    "in a role, the role comes along by its path when needed, and the playbook goes beside the roles folder",
    function()
      local idx = p.index({ ["roles/web/tasks/main.yml"] = "- debug: msg=hi\n" })

      local context = evaluate.context(idx, p.path("roles/web/tasks/main.yml"), 0)
      local plain = evaluate.playbook({ context = context, host = "bob", expression = "{{ port }}", source = {} }, "t")
      local lines = evaluate.playbook(
        { context = context, host = "bob", expression = "{{ port }}", source = {}, roles = true },
        "t"
      )

      eq(p.ROOT, context.dir)
      eq("  tasks:", plain[3])
      eq({ "  roles:", '    - role: "/lab/roles/web"' }, { lines[3], lines[4] })
    end
  )

  t.it("a bare expression gets braces, a braced one stays", function()
    eq({ "{{ port + 1 }}", "a {{ b }}" }, { evaluate.braced("port + 1"), evaluate.braced("a {{ b }}") })
  end)

  t.it("the answer is the debug message, or the reason Ansible gave", function()
    local ok = 'bob | SUCCESS => {\n    "msg": [1, "two"]\n}\n'
    local failed = "bob | FAILED! => {\n"
      .. "    \"msg\": \"Task failed: Error while resolving value for 'msg': 'nope' is undefined\"\n}\n"

    eq({
      { ok = true, value = { 1, "two" } },
      { ok = false, problem = "'nope' is undefined" },
      { ok = false, problem = "Decryption failed" },
    }, {
      evaluate.parse(ok),
      evaluate.parse(failed, "exit 2"),
      evaluate.parse("", "Decryption failed"),
    })
  end)
end)

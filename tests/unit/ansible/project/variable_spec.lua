local t = require("test.testutil")
local hover = require("pantry.ansible.project.present.hover")
local inventory = require("pantry.ansible.project.core.inventory")
local lookup = require("pantry.ansible.project.core.lookup")
local p = require("tests.helpers.ansible_project")
local eq = t.eq

t.describe("ansible K on a variable and on hosts", function()
  t.before_each(p.needs_yaml)

  t.it("a variable lists every definition, the winner first, and a final value an evaluation gave", function()
    local idx = p.index({
      ["site.yml"] = "- hosts: all\n  roles: [web]\n  tasks:\n    - set_fact:\n        port: 82\n",
      ["roles/web/defaults/main.yml"] = "port: 8080\n",
      ["group_vars/web.yml"] = "port: !vault |\n  $ANSIBLE_VAULT;1.1;AES256\n",
      ["inventory.ini"] = "[web]\nbob port=81\n",
    })

    local lines = hover.variable(
      p.ROOT,
      "port",
      lookup.definitions(idx, "port"),
      { ok = true, host = "bob", value = 82 },
      false,
      "x"
    )

    eq({
      "**port**",
      "Final value for bob: `82`",
      "",
      "Definitions, the one that wins first:",
      "- set_fact  site.yml:5  82",
      "- inventory host vars  inventory.ini:2  81",
      "- inventory group_vars  group_vars/web.yml:1  encrypted",
      "- role defaults  roles/web/defaults/main.yml:1  8080",
    }, lines)
  end)

  t.it("a final value that needs a vault is never shown, and says why", function()
    local lines = hover.final({ ok = false, host = "bob", problem = "Decryption failed (no vault secrets were found)" })

    eq({ "No final value for bob. It comes from a vault, and the jar never decrypts a vault." }, lines)
  end)

  t.it("a final value that is a table shows as YAML", function()
    local lines = hover.final({ ok = true, host = "bob", value = { users = { "ann", "bo" }, port = 80 } })

    eq({ "Final value for bob:", "```yaml", "port: 80", "users:", "  - ann", "  - bo", "```" }, lines)
  end)

  t.it("without an evaluation, a variable names the key that evaluates it", function()
    local lines = hover.variable(p.ROOT, "port", {}, nil, false, "<leader>ae")

    eq({ "**port**", "`<leader>ae` shows its value for a host.", "", "Defined nowhere in the project." }, lines)
  end)

  t.it("a variable Ansible sets at run time says so", function()
    local lines = hover.variable(p.ROOT, "item", {}, nil, false, "<leader>ae", true)

    eq({ "**item**", "`<leader>ae` shows its value for a host.", "", "Set by Ansible at run time." }, lines)
  end)

  t.it("a hosts pattern matches the hosts of the inventory, read as text", function()
    local idx = p.index({
      ["inventory.ini"] = "[web]\nann\nbob\n[db]\ncarl\n[admin:children]\nweb\n",
      ["inventory/hosts.yml"] = "all:\n  children:\n    edge:\n      hosts:\n        dora:\n",
    }, { inventory = { "inventory/hosts.yml" } })
    local match = function(pattern)
      return inventory.match(idx.inventory, pattern)
    end

    eq({ "ann", "bob" }, match("admin"))
    eq({ "ann", "carl", "dora" }, match("all:!bob"))
    eq({ "bob" }, match("admin:&b*"))
    eq({ "carl", "dora" }, match("!admin"))
    eq({ "ann", "dora" }, match("~^(ann|dora)$"))
    eq({ "localhost" }, match("localhost"))
    eq({ "**hosts: admin**", "Matches 2 hosts:", "- ann", "- bob" }, hover.hosts("admin", match("admin")))
  end)

  t.it("a dynamic inventory is never run for K, which names the key that lists its hosts", function()
    eq(
      { "**hosts: web**", "The inventory is a script, which K never runs. `<leader>as` lists its hosts." },
      hover.hosts("web", nil, "<leader>as")
    )
  end)
  t.it("the inventory graph gives the hosts and their groups", function()
    local graph = inventory.graph({
      "@all:",
      "  |--@ungrouped:",
      "  |--@admin:",
      "  |  |--bob",
      "  |  |--mouse",
      "  |--@web:",
      "  |  |--mouse",
    })

    eq({ { "bob", "mouse" }, { "admin", "web" } }, { graph.hosts, graph.members.mouse })
  end)
end)

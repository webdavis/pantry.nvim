local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n

t.describe("ansible results health", function()
  Helpers.new_child()

  t.it("checkhealth names the program the host list reads the inventory with, and warns when it is missing", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    n.exec_lua("require('pantry').setup({ yamlect = {}, ansible = { command = { '/nowhere/ansible-playbook' } } })")
    n.command("cd " .. root)

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    t.matches("WARNING the host list needs /nowhere/ansible%-inventory, which is not installed", report)
  end)
end)

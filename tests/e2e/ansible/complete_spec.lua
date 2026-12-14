local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

t.describe("ansible command completion", function()
  Helpers.new_child()

  t.it("Tab completes the second word of a vault action", function()
    ansible.setup()

    eq({ "decrypt", "diff" }, n.fn.getcompletion("Ansible vault d", "cmdline"))
  end)
end)

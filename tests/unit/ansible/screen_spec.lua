local t = require("test.testutil")
local screen = require("pantry.ansible.core.screen")
local eq = t.eq

t.describe("ansible terminal screen", function()
  t.it("a play banner in the output shows that Ansible is playing", function()
    local lines = { "", "PLAY [Configure Homelab] *********************", "" }

    eq(true, screen.shows_play(lines))
  end)

  t.it("output before the first play shows no play", function()
    local lines = { "[WARNING]: provided hosts list is empty", "ERROR! the playbook could not be found" }

    eq(false, screen.shows_play(lines))
  end)
end)

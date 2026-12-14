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

  t.it("a last line that asks for a password, a passphrase or a vault password asks for a password", function()
    local asks = vim.tbl_map(screen.asks_password, {
      "BECOME password: ",
      "SSH password:",
      "Vault password (default): ",
      "Enter passphrase for key '/home/me/.ssh/id_ed25519':",
      "Deploy password:",
    })

    eq({ true, true, true, true, true }, asks)
  end)

  t.it("output that only mentions a password asks for nothing", function()
    local asks = vim.tbl_map(screen.asks_password, {
      "TASK [Set the password] ********",
      'ok: [bob] => {"password": "set"}',
      "",
    })

    eq({ false, false, false }, asks)
  end)
end)

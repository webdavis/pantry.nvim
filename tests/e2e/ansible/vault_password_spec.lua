local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n
local eq = t.eq

t.describe("ansible vault password", function()
  Helpers.new_child()

  t.it("a typed password opens without the spaces around it, as Ansible reads it", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { password = "none" })
    v.setup()
    n.api.nvim_input(":edit " .. root .. "/vault.yml<CR>")
    v.wait_for_prompt()

    n.api.nvim_input("  " .. v.PASSWORD .. "  <CR>")

    v.wait_decrypted(root .. "/vault.yml")
    eq(v.SECRETS.default, v.lines())
  end)

  t.it("a typed password with a line break is refused and says why", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { password = "none" })
    v.setup()
    n.command("set columns=160")
    n.api.nvim_input(":edit " .. root .. "/vault.yml<CR>")
    v.wait_for_prompt()

    n.api.nvim_input(v.PASSWORD .. "<C-V><C-J>x<CR>")

    v.wait_notice("stays encrypted")
    eq(
      { v.VAULTS.default, { "ansible: vault.yml stays encrypted: a vault password cannot contain a line break" } },
      { v.lines(), v.notices() }
    )
  end)

  t.it("the password prompt is cleared once the password for K is typed", function()
    v.needs_ansible()
    local root = v.project({ ["group_vars/all/vars.yml"] = v.inline("db_password") }, { password = "none" })
    v.setup()
    local ui = Screen.new(80, 24, nil, n.get_session())
    n.command("edit " .. root .. "/group_vars/all/vars.yml")
    n.api.nvim_win_set_cursor(0, { 3, 4 })
    n.api.nvim_input("K")
    v.wait_for_prompt()

    n.api.nvim_input(v.PASSWORD .. "<CR>")
    v.wait_float()

    ui:expect({ any = vim.pesc(v.SECRETS.inline), none = vim.pesc("Vault password") })
  end)

  t.it("a wrong password leaves the buffer as the file is and says so in one line", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default, ["pw.txt"] = { "not-the-password" } })
    v.setup()

    n.command("edit " .. root .. "/vault.yml")

    eq(
      { v.VAULTS.default, false, { "ansible: vault.yml stays encrypted: wrong vault password" } },
      { v.lines(), n.api.nvim_get_option_value("modified", { buf = 0 }), v.notices() }
    )
  end)

  t.it("without a password file, the password is asked once, hidden, and opens every vault of the project", function()
    v.needs_ansible()
    local root = v.project({ ["a.yml"] = v.VAULTS.default, ["b.yml"] = v.VAULTS.old }, { password = "none" })
    v.setup()
    local ui = Screen.new(60, 8, nil, n.get_session())
    n.api.nvim_input(":edit " .. root .. "/a.yml<CR>")
    v.wait_for_prompt()
    n.api.nvim_input(v.PASSWORD)
    ui:expect({ any = vim.pesc("Vault password: ************"), none = vim.pesc(v.PASSWORD) })

    n.api.nvim_input("<CR>")
    v.wait_decrypted(root .. "/a.yml")
    n.api.nvim_input(":edit " .. root .. "/b.yml<CR>")
    v.wait_decrypted(root .. "/b.yml")

    eq({ v.SECRETS.old, "" }, { v.lines(), n.fn.histget("@", -1) })
    eq(nil, n.exec_capture("messages"):find(v.PASSWORD, 1, true))
  end)

  t.it("a wrong typed password says so, and the next open asks again", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { password = "none" })
    v.setup()
    n.api.nvim_input(":edit " .. root .. "/vault.yml<CR>")
    v.wait_for_prompt()
    n.api.nvim_input("not-the-password<CR>")
    v.wait_notice("wrong vault password")

    n.api.nvim_input(":edit!<CR>")
    v.wait_for_prompt()
    n.api.nvim_input(v.PASSWORD .. "<CR>")

    v.wait_decrypted(root .. "/vault.yml")
    eq(v.SECRETS.default, v.lines())
  end)

  t.it("the notice after a typed password starts on its own line, with no hit-enter prompt", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { password = "none" })
    n.exec_lua("require('pantry').setup({ yamlect = {}, ansible = { trusted_folders = { ... } } })", root)
    local ui = Screen.new(80, 8, nil, n.get_session())
    n.api.nvim_input(":edit " .. root .. "/vault.yml<CR>")
    v.wait_for_prompt()

    n.api.nvim_input("not-the-password<CR>")

    ui:expect({
      any = "ansible: vault.yml stays encrypted: wrong vault password",
      none = { "Press ENTER", "Vault password" },
    })
  end)
end)

local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local FAIL_ENCRYPT = 'case "$1" in encrypt) echo "[ERROR]: scratch failure" >&2; exit 1;; esac'

t.describe("ansible vault leaks", function()
  Helpers.new_child()

  t.it("gf, K, cursor moves and a failed save in a decrypted vault echo none of its text", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { before = FAIL_ENCRYPT })
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    n.api.nvim_buf_set_lines(0, -1, -1, false, { "note: vault_MARKER_word" })

    n.api.nvim_win_set_cursor(0, { 1, 22 })
    n.api.nvim_input("gfK")
    n.api.nvim_input(":3<CR>wwgfK")
    n.api.nvim_input("ggjw$0bGe")
    n.api.nvim_input(":write<CR>")

    v.wait_notice("is not saved")
    eq({ {}, {} }, { v.leaks(), v.leaks("vault_MARKER_word") })
  end)
end)

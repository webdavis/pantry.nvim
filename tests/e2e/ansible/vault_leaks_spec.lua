local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local FAIL_ENCRYPT = 'case "$1" in encrypt) echo "[ERROR]: scratch failure" >&2; exit 1;; esac'

t.describe("ansible vault leaks", function()
  Helpers.new_child()

  t.it("visual K and gx in a decrypted vault hand no text to another program", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("set columns=160")
    n.exec_lua([[
      _G.handed = {}
      vim.api.nvim_create_user_command("Look", function(call)
        table.insert(_G.handed, call.args)
      end, { nargs = "*" })
      vim.o.keywordprg = ":Look"
      vim.ui.open = function(target)
        table.insert(_G.handed, target)
      end
      -- The test Neovim has no default gx, so this one does what it does.
      vim.keymap.set({ "n", "x" }, "gx", function()
        for _, url in ipairs(require("vim.ui")._get_urls()) do
          vim.ui.open(url)
        end
      end)
    ]])
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    n.api.nvim_buf_set_lines(0, 0, 1, false, { "vault_url: https://MARKER-url-96.example.invalid" })
    n.api.nvim_win_set_cursor(0, { 1, 20 })

    Helpers.type_keys("veK")
    Helpers.type_keys("gx")
    Helpers.type_keys("vEgx")

    eq({
      {},
      {
        "ansible: in a decrypted vault, visual K hands no text to another program.",
        "ansible: in a decrypted vault, gx hands no text to another program.",
        "ansible: in a decrypted vault, gx hands no text to another program.",
      },
    }, { n.exec_lua("return _G.handed"), v.notices() })
  end)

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

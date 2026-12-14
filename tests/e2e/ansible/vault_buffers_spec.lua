local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open = function(root)
  n.command("edit " .. root .. "/vault.yml")
  v.wait_decrypted(root .. "/vault.yml")
end

t.describe("ansible vault buffers", function()
  Helpers.new_child()

  t.it("gf in a vault reopened after :bdelete echoes none of its text", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    open(root)
    n.command("bdelete")
    open(root)
    n.api.nvim_win_set_cursor(0, { 1, 22 })

    n.api.nvim_input("gf")

    v.wait_notice("gf follows only vault_ variables")
    eq({}, v.leaks())
  end)

  t.it("a vault reopened after :bdelete that stays encrypted saves as a plain file", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    open(root)
    n.command("bdelete")
    vim.fn.writefile({ "wrong-password" }, root .. "/pw.txt")
    n.command("edit " .. root .. "/vault.yml")
    v.wait_notice("stays encrypted")

    n.command("write")

    eq({ v.VAULTS.default, { "ansible: vault.yml stays encrypted: wrong vault password" } }, {
      vim.fn.readfile(root .. "/vault.yml"),
      v.notices(),
    })
  end)

  t.it("a vault changed on disk that no longer opens is an encrypted file again, saved as it is", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    open(root)
    vim.fn.writefile({ "wrong-password" }, root .. "/pw.txt")
    vim.fn.writefile(v.VAULTS.old, root .. "/vault.yml")
    n.command("edit")
    v.wait_notice("stays encrypted")

    n.command("write")

    eq({ v.VAULTS.old, v.VAULTS.old, vim.NIL, { "ansible: vault.yml stays encrypted: wrong vault password" } }, {
      v.lines(),
      vim.fn.readfile(root .. "/vault.yml"),
      n.fn.getbufvar("%", "pantry_ansible_vault", vim.NIL),
      v.notices(),
    })
  end)

  t.it(":edit! and reopening after :bwipeout show the vault decrypted again, as a guarded vault", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    open(root)
    n.api.nvim_buf_set_lines(0, -1, -1, false, { "extra: MARKER-typed-92" })

    n.command("edit!")
    local reread = { v.lines(), n.api.nvim_get_option_value("swapfile", { buf = 0 }) }
    n.command("bwipeout")
    open(root)

    eq({
      { v.SECRETS.default, false },
      { v.SECRETS.default, false },
    }, { reread, { v.lines(), n.api.nvim_get_option_value("swapfile", { buf = 0 }) } })
  end)
end)

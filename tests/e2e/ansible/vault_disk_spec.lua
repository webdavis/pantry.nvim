local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

t.describe("ansible vault on disk", function()
  Helpers.new_child()

  t.it("a decrypted vault leaves no swap file, even when Neovim is killed", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    local editor = v.editor_in(root)
    editor.command("set updatecount=1")
    editor.command("edit " .. root .. "/vault.yml")
    editor.command("normal! Goextra: MARKER-typed-77")
    editor.command("silent! preserve")

    editor.kill()

    eq({}, v.files_holding(v.MARKER, { root }))
  end)

  t.it("a decrypted vault gets no ShaDa entry", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! jma")
    local shada = n.fn.tempname()

    n.command("wshada! " .. shada)

    eq({}, v.files_holding("vault.yml", { shada }))
  end)

  t.it("a save leaves no undo file, backup or write-backup", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    n.exec_lua("vim.o.undofile, vim.o.backup, vim.o.writebackup = true, true, true")
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! Goextra: MARKER-typed-31")

    n.command("write")

    eq({}, v.files_holding(v.MARKER, v.child_places(root)))
  end)

  t.it("a decrypted vault has 'undofile' off, so no command writes its undo history", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    n.exec_lua("vim.o.undofile = true")
    v.setup()

    n.command("edit " .. root .. "/vault.yml")

    eq(false, n.api.nvim_get_option_value("undofile", { buf = 0 }))
  end)
end)

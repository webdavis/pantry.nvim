local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local disable = function()
  n.exec_lua([[require("pantry.ansible").disable()]])
end

t.describe("ansible vault setup", function()
  Helpers.new_child()

  t.it("a vault closed by disable keeps its decrypted lines from U and from an undo file", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    n.command("normal! A changed")

    disable()
    n.command("setlocal undofile")
    n.command("write!")
    n.command("silent! normal! U")

    eq({ {}, {} }, {
      v.files_holding(v.MARKER, v.child_places(root)),
      vim.tbl_filter(function(line)
        return line:find(v.MARKER, 1, true) ~= nil
      end, v.lines()),
    })
  end)

  t.it("setup with enabled false closes a decrypted vault, so a write keeps it encrypted", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")

    n.exec_lua([[require("pantry.ansible").setup({ enabled = false })]])
    n.command("write!")

    eq({ v.VAULTS.default, v.VAULTS.default }, { v.lines(), vim.fn.readfile(root .. "/vault.yml") })
  end)

  t.it("disable forgets the vault password, so the next open asks again", function()
    v.needs_ansible()
    local root = v.project({ ["a.yml"] = v.VAULTS.default, ["b.yml"] = v.VAULTS.old }, { password = "none" })
    v.setup()
    n.api.nvim_input(":edit " .. root .. "/a.yml<CR>")
    v.wait_for_prompt()
    n.api.nvim_input(v.PASSWORD .. "<CR>")
    v.wait_decrypted(root .. "/a.yml")

    disable()
    v.setup()
    n.api.nvim_input(":edit " .. root .. "/b.yml<CR>")

    v.wait_for_prompt()
  end)

  t.it("disable puts the encrypted text back in a decrypted buffer and says which changes are lost", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! Goextra: MARKER-typed-60")

    disable()

    eq({
      v.VAULTS.default,
      false,
      vim.NIL,
      { "ansible: closed the decrypted vault.yml; its unsaved changes are lost." },
    }, {
      v.lines(),
      n.api.nvim_get_option_value("modified", { buf = 0 }),
      n.fn.getbufvar("%", "pantry_ansible_vault", vim.NIL),
      v.notices(),
    })
  end)

  t.it("a second setup keeps a decrypted vault decrypted, and its save encrypted", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")

    v.setup()
    n.command("normal! Goextra: MARKER-typed-61")
    n.command("write")

    eq(
      { "$ANSIBLE_VAULT;1.1;AES256", vim.list_extend(vim.deepcopy(v.SECRETS.default), { "extra: MARKER-typed-61" }) },
      {
        v.header(root .. "/vault.yml"),
        v.decrypt(root .. "/vault.yml"),
      }
    )
  end)

  t.it("disable takes back the ShaDa settings it added", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    local before = n.api.nvim_get_option_value("shada", {})
    v.setup()
    n.command("edit " .. root .. "/vault.yml")

    disable()

    eq(before, n.api.nvim_get_option_value("shada", {}))
  end)

  t.it("checkhealth names the project's ansible-vault and password source without running the source", function()
    local root = v.project({
      ["ansible.cfg"] = { "[defaults]", "vault_password_file = pw.sh" },
      ["pw.sh"] = { "#!/bin/sh", "touch ran", "echo " .. v.PASSWORD },
    })
    vim.fn.setfperm(root .. "/pw.sh", "rwxr-xr-x")
    v.setup()
    n.command("cd " .. root)

    n.command("checkhealth pantry")

    local report = table.concat(v.lines(), "\n")
    eq({ true, true, false, false }, {
      report:find("vault: " .. root .. " runs", 1, true) ~= nil,
      report:find("vault: " .. root .. " names a vault password source", 1, true) ~= nil,
      report:find(v.PASSWORD, 1, true) ~= nil,
      vim.uv.fs_stat(root .. "/ran") ~= nil,
    })
  end)
end)

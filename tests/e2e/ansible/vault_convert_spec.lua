local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n
local eq = t.eq

local PLAIN = { "vault_db_password: MARKER-plain-3e1" }

local on_encrypt = function(shell)
  return ('case "$1" in encrypt) %s;; esac'):format(shell)
end

local open_plain = function(opts)
  local root = v.project({ ["secrets.yml"] = PLAIN }, opts)
  v.setup()
  n.command("set columns=160")
  n.command("edit " .. root .. "/secrets.yml")
  return root
end

local count_reloads = function()
  n.exec_lua([[
    vim.o.autoread = true
    _G.reloads = 0
    vim.api.nvim_create_autocmd("BufReadPost", {
      callback = function()
        _G.reloads = _G.reloads + 1
      end,
    })
  ]])
end

local guarded = function()
  return {
    n.api.nvim_get_option_value("swapfile", { buf = 0 }),
    n.api.nvim_get_option_value("modified", { buf = 0 }),
    n.eval("get(b:, 'pantry_ansible_vault', v:false)"),
  }
end

t.describe("ansible vault encrypt", function()
  Helpers.new_child()

  t.it(":checktime reloads nothing after an encrypt and a disable", function()
    v.needs_ansible()
    open_plain()
    count_reloads()
    n.command("Ansible vault encrypt")

    n.exec_lua([[require("pantry.ansible").disable()]])
    n.command("checktime")

    eq(0, n.exec_lua("return _G.reloads"))
  end)

  t.it("encrypts the plain file with the project's vault ID and keeps it open decrypted", function()
    v.needs_ansible()
    local root = open_plain({ password = "identity" })

    n.command("Ansible vault encrypt")

    eq(
      { "$ANSIBLE_VAULT;1.2;AES256;dev", PLAIN, PLAIN, { false, false, true } },
      { v.header(root .. "/secrets.yml"), v.decrypt(root .. "/secrets.yml"), v.lines(), guarded() }
    )
  end)

  t.it("a typed password with a line break leaves the file plain and says why", function()
    v.needs_ansible()
    local root = open_plain({ password = "none" })
    n.api.nvim_input(":Ansible vault encrypt<CR>")
    v.wait_for_prompt()

    n.api.nvim_input("new-pass<C-V><C-J>87<CR>")

    v.wait_notice("is not saved")
    eq({
      PLAIN,
      { "ansible: secrets.yml is not saved, the file is unchanged: a vault password cannot contain a line break" },
    }, {
      vim.fn.readfile(root .. "/secrets.yml"),
      v.notices(),
    })
  end)

  t.it("a vault ID that the project does not name stops the encrypt and says which exist", function()
    v.needs_ansible()
    local root = open_plain({ password = "identities" })
    n.api.nvim_input(":Ansible vault encrypt<CR>")
    v.wait_for_prompt()

    n.api.nvim_input("<C-u>stage<CR>")

    v.wait_notice("no vault ID")
    eq({ PLAIN, { "ansible: no vault ID stage. The vault IDs are dev, prod." } }, {
      vim.fn.readfile(root .. "/secrets.yml"),
      v.notices(),
    })
  end)

  t.it("asks which vault ID to use when the project has several", function()
    v.needs_ansible()
    local root = open_plain({ password = "identities" })
    n.api.nvim_input(":Ansible vault encrypt<CR>")
    v.wait_for_prompt()

    n.api.nvim_input("<C-u>prod<CR>")

    v.wait_for("return vim.b.pantry_ansible_vault == true")
    eq("$ANSIBLE_VAULT;1.2;AES256;prod", v.header(root .. "/secrets.yml"))
  end)

  t.it("a failed encrypt leaves the file plain and says why", function()
    v.needs_ansible()
    local root = open_plain({ before = on_encrypt('echo "[ERROR]: scratch failure" >&2; exit 1') })

    n.command("Ansible vault encrypt")

    eq({
      PLAIN,
      { false },
      { "ansible: secrets.yml is not saved, the file is unchanged: ansible-vault said scratch failure" },
    }, {
      vim.fn.readfile(root .. "/secrets.yml"),
      { n.eval("get(b:, 'pantry_ansible_vault', v:false)") },
      v.notices(),
    })
  end)
end)

local open_vault = function()
  local root = v.project({ ["vault.yml"] = v.VAULTS.default })
  v.setup()
  n.command("edit " .. root .. "/vault.yml")
  return root
end

local decrypt_answering = function(key)
  local ui = Screen.new(100, 10, nil, n.get_session())
  n.api.nvim_input(":Ansible vault decrypt<CR>")
  ui:expect({ any = vim.pesc("vault.yml will be plain text on disk. Decrypt it?") })
  n.api.nvim_input(key)
end

t.describe("ansible vault decrypt", function()
  Helpers.new_child()

  t.it(":checktime reloads nothing after a decrypt", function()
    v.needs_ansible()
    open_vault()
    count_reloads()
    decrypt_answering("d")
    v.wait_for("return vim.b.pantry_ansible_vault == nil")

    n.command("checktime")

    eq(0, n.exec_lua("return _G.reloads"))
  end)

  t.it("refuses when another editor saved the vault since it was read", function()
    v.needs_ansible()
    local root = open_vault()
    n.command("set columns=160")
    vim.fn.writefile(v.VAULTS.old, root .. "/vault.yml")

    n.command("Ansible vault decrypt")

    eq({
      v.VAULTS.old,
      { "ansible: vault.yml changed on disk since it was read, so it is not saved. :w! saves over it." },
    }, {
      vim.fn.readfile(root .. "/vault.yml"),
      v.notices(),
    })
  end)

  t.it("asks first, then writes the file plain and leaves the buffer a plain file", function()
    v.needs_ansible()
    local root = open_vault()

    decrypt_answering("d")

    v.wait_for("return vim.b.pantry_ansible_vault == nil")
    eq({ v.SECRETS.default, v.SECRETS.default, false }, {
      vim.fn.readfile(root .. "/vault.yml"),
      v.lines(),
      n.api.nvim_get_option_value("modified", { buf = 0 }),
    })
  end)

  t.it("a refused question leaves the file encrypted", function()
    v.needs_ansible()
    local root = open_vault()

    decrypt_answering("c")

    eq({ v.VAULTS.default, true }, {
      vim.fn.readfile(root .. "/vault.yml"),
      n.eval("get(b:, 'pantry_ansible_vault', v:false)"),
    })
  end)

  t.it("a failed write leaves the file encrypted and says why", function()
    v.needs_ansible()
    local root = open_vault()
    vim.fn.setfperm(root, "r-xr-xr-x")

    decrypt_answering("d")

    v.wait_notice("vault.yml is not saved, the file is unchanged")
    vim.fn.setfperm(root, "rwxr-xr-x")
    eq({ v.VAULTS.default, true }, {
      vim.fn.readfile(root .. "/vault.yml"),
      n.eval("get(b:, 'pantry_ansible_vault', v:false)"),
    })
  end)
end)

local rekey_typing = function(before, first, second)
  local root = v.project({ ["vault.yml"] = v.VAULTS.default }, { before = before })
  v.setup()
  n.command("set columns=160")
  n.command("edit " .. root .. "/vault.yml")
  n.api.nvim_input(":Ansible vault rekey<CR>")
  v.wait_for_prompt()
  n.api.nvim_input(first .. "<CR>" .. second .. "<CR>")
  return root
end

t.describe("ansible vault rekey", function()
  Helpers.new_child()

  t.it(":checktime reloads nothing after a rekey", function()
    v.needs_ansible()
    rekey_typing(nil, "new-pass-83", "new-pass-83")
    v.wait_notice("vault.yml has its new password")
    count_reloads()

    n.command("checktime")

    eq({ 0, v.SECRETS.default }, { n.exec_lua("return _G.reloads"), v.lines() })
  end)

  t.it("refuses when another editor saved the vault since it was read", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    vim.fn.writefile(v.VAULTS.old, root .. "/vault.yml")

    n.command("Ansible vault rekey")

    eq({
      v.VAULTS.old,
      { "ansible: vault.yml changed on disk since it was read, so it is not saved. :w! saves over it." },
    }, {
      vim.fn.readfile(root .. "/vault.yml"),
      v.notices(),
    })
  end)

  t.it("a new password with a line break changes nothing and says why", function()
    v.needs_ansible()
    local root = rekey_typing(nil, "new-pass<C-V><C-J>85", "new-pass<C-V><C-J>85")

    v.wait_notice("keeps its old password")
    eq({
      v.VAULTS.default,
      { "ansible: vault.yml keeps its old password: a vault password cannot contain a line break" },
    }, {
      vim.fn.readfile(root .. "/vault.yml"),
      v.notices(),
    })
  end)

  t.it("a new password is used without the spaces around it, as Ansible reads it", function()
    v.needs_ansible()
    local root = rekey_typing(nil, "  new-pass-86  ", "  new-pass-86  ")

    v.wait_notice("vault.yml has its new password")
    vim.fn.writefile({ "new-pass-86" }, root .. "/pw.txt")
    eq(v.SECRETS.default, v.decrypt(root .. "/vault.yml"))
  end)

  t.it("encrypts the file with a new password typed twice, and keeps the buffer as it is", function()
    v.needs_ansible()
    local root = rekey_typing(nil, "new-pass-81", "new-pass-81")

    v.wait_notice("vault.yml has its new password")
    vim.fn.writefile({ "new-pass-81" }, root .. "/pw.txt")
    eq({ v.SECRETS.default, v.SECRETS.default, {} }, {
      v.decrypt(root .. "/vault.yml"),
      v.lines(),
      v.leaks("new-pass-81"),
    })
  end)

  t.it("two different passwords change nothing", function()
    v.needs_ansible()
    local root = rekey_typing(nil, "new-pass-81", "new-pass-82")

    v.wait_notice("ansible: vault.yml keeps its old password: the two passwords differ")
    eq(v.VAULTS.default, vim.fn.readfile(root .. "/vault.yml"))
  end)

  t.it("a failed encrypt leaves the file with its old password", function()
    v.needs_ansible()
    local root = rekey_typing(on_encrypt("exit 1"), "new-pass-81", "new-pass-81")

    v.wait_notice("ansible: vault.yml keeps its old password: ansible-vault failed")
    eq(v.VAULTS.default, vim.fn.readfile(root .. "/vault.yml"))
  end)
end)

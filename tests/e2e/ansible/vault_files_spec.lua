local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n
local eq = t.eq

-- Encrypts and decrypts raw bytes with the project's password file, without Neovim's text mode.
local seal_bytes = function(root, data)
  local argv =
    vim.list_extend(v.program(), { "encrypt", "--vault-password-file", root .. "/pw.txt", "--output", "-", "-" })
  return vim.system(argv, { stdin = data }):wait().stdout
end

local open_bytes = function(root, path)
  local argv =
    vim.list_extend(v.program(), { "decrypt", "--vault-password-file", root .. "/pw.txt", "--output", "-", path })
  return vim.system(argv):wait().stdout
end

local round_trip = function(data, opts)
  local root = v.project({})
  local file = io.open(root .. "/vault.yml", "wb")
  file:write(seal_bytes(root, data))
  file:close()
  v.setup()
  n.command(opts or "set fixeol")
  n.command("edit " .. root .. "/vault.yml")
  n.command("silent %s/line1/line9/")
  n.command("write")
  return open_bytes(root, root .. "/vault.yml")
end

t.describe("ansible vault files", function()
  Helpers.new_child()

  t.it("a save keeps CRLF line ends, a BOM, latin-1 and NUL bytes as they were", function()
    v.needs_ansible()
    eq({
      "a: line9\r\nb: 2\r\n",
      "\239\187\191a: line9\n",
      "a: line9 \233\n",
      "a: line9\0x\n",
    }, {
      round_trip("a: line1\r\nb: 2\r\n"),
      round_trip("\239\187\191a: line1\n"),
      round_trip("a: line1 \233\n"),
      round_trip("a: line1\0x\n"),
    })
  end)

  t.it("a save keeps a missing final newline missing with 'nofixeol', and adds it as Neovim does without", function()
    v.needs_ansible()
    eq({ "a: line9", "a: line9\n" }, { round_trip("a: line1", "set nofixeol"), round_trip("a: line1") })
  end)

  t.it("a notice too long for the command line keeps its reason whole in :messages, with no Press ENTER", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    n.exec_lua("_G.builtin_notify = vim.notify")
    v.setup()
    n.exec_lua("vim.notify = _G.builtin_notify")
    Screen.new(60, 8, nil, n.get_session())
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! Goextra: MARKER-typed-34")
    vim.fn.setfperm(root, "r-xr-xr-x")

    n.api.nvim_input(":write<CR>")
    vim.wait(10000, function()
      return n.exec_capture("messages") ~= ""
    end, 50)
    vim.fn.setfperm(root, "rwxr-xr-x")

    local said = n.exec_capture("messages")
    eq({ "n", true }, {
      n.api.nvim_get_mode().mode,
      said:find("is not saved, the file is unchanged: EACCES: permission denied", 1, true) ~= nil,
    })
  end)

  t.it("a vault whose vault ID has no password source in the project opens read-only and says why", function()
    v.needs_ansible()
    local root = v.project({
      ["ansible.cfg"] = { "[defaults]", "vault_identity_list = prod@pw.txt" },
      ["vault.yml"] = v.VAULTS.dev,
    })
    v.setup()
    n.command("set columns=160")

    n.command("edit " .. root .. "/vault.yml")

    eq({
      { v.SECRETS.dev[1] },
      true,
      {
        "ansible: vault.yml opens read-only: the project names no password for the vault ID dev, so it cannot be saved.",
      },
    }, { v.lines(), n.api.nvim_get_option_value("readonly", { buf = 0 }), v.notices() })
  end)

  t.it(
    "a vault with a vault ID the project does not name saves under that ID with the project's password file",
    function()
      v.needs_ansible()
      local root = v.project({ ["vault.yml"] = v.VAULTS.dev })
      v.setup()
      n.command("edit " .. root .. "/vault.yml")
      v.wait_decrypted(root .. "/vault.yml")
      n.command("normal! Goextra: MARKER-typed-31")

      n.command("write")

      eq({ "$ANSIBLE_VAULT;1.2;AES256;dev", { v.SECRETS.dev[1], "extra: MARKER-typed-31" }, {} }, {
        v.header(root .. "/vault.yml"),
        v.decrypt(root .. "/vault.yml"),
        v.notices(),
      })
    end
  )

  t.it("a save leaves a vault with other hard links as it was and says why", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    vim.uv.fs_link(root .. "/vault.yml", root .. "/other.yml")
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! Goextra: MARKER-typed-32")

    n.command("write")

    eq({
      v.VAULTS.default,
      {
        "ansible: vault.yml is not saved, the file is unchanged: it has other hard links, which would keep its old text",
      },
    }, { vim.fn.readfile(root .. "/vault.yml"), v.notices() })
  end)

  t.it("a save follows no link planted at the name of its temporary file", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    local pid = n.fn.getpid()
    vim.uv.fs_symlink(root .. "/planted.yml", ("%s/.vault.yml.pantry-%d"):format(root, pid))
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! Goextra: MARKER-typed-33")

    n.command("write")

    eq({ false, v.VAULTS.default }, {
      vim.uv.fs_stat(root .. "/planted.yml") ~= nil,
      vim.fn.readfile(root .. "/vault.yml"),
    })
  end)

  t.it("an ansible-vault killed while it decrypts leaves the vault encrypted and says so", function()
    v.needs_ansible()
    local root = v.project(
      { ["vault.yml"] = v.VAULTS.default },
      { before = 'case "$1" in encrypt) ;; *) kill -9 $$;; esac' }
    )
    v.setup()
    n.command("set columns=160")

    n.command("edit " .. root .. "/vault.yml")

    eq({ v.VAULTS.default, vim.NIL, { "ansible: vault.yml stays encrypted: ansible-vault failed" } }, {
      v.lines(),
      n.fn.getbufvar("%", "pantry_ansible_vault", vim.NIL),
      v.notices(),
    })
  end)

  t.it("an encrypted file in an Ansible project opens decrypted", function()
    v.needs_ansible()
    local root = v.project({ ["group_vars/all/vault.yml"] = v.VAULTS.default })
    v.setup()

    n.command("edit " .. root .. "/group_vars/all/vault.yml")

    eq({ v.SECRETS.default, true }, { v.lines(), n.api.nvim_buf_get_var(0, "pantry_ansible_vault") })
  end)

  t.it("a save writes the file encrypted again, under the vault ID in its header", function()
    v.needs_ansible()
    local root = v.project({ ["dev.yml"] = v.VAULTS.dev }, { password = "identity" })
    v.setup()
    n.command("edit " .. root .. "/dev.yml")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "vault_db_password: MARKER-new-0e1" })

    n.command("write")

    local path = root .. "/dev.yml"
    eq(
      { "$ANSIBLE_VAULT;1.2;AES256;dev", { "vault_db_password: MARKER-new-0e1" }, false },
      { v.header(path), v.decrypt(path), n.api.nvim_get_option_value("modified", { buf = 0 }) }
    )
  end)

  t.it("a save that changes nothing leaves the file as it was", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    n.command("normal! xu")

    n.command("write")

    eq(v.VAULTS.default, vim.fn.readfile(root .. "/vault.yml"))
  end)

  t.it("the jar's keys map in a decrypted vault, even one yamlect did not name Ansible", function()
    v.needs_ansible()
    local root = v.project({ ["secrets"] = v.VAULTS.default })
    v.setup({ keys = { ["<leader>ar"] = "run" } })

    n.command("edit " .. root .. "/secrets")

    eq(1, n.fn.maparg("<Bslash>ar", "n", false, true).buffer)
  end)
end)

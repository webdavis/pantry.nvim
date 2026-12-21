local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local CHANGED = { "vault_db_password: MARKER-db-7f3a", "vault_api_token: MARKER-api-91c2", "extra: MARKER-typed-48" }

local open_changed = function()
  local root = v.project({ ["vault.yml"] = v.VAULTS.default })
  v.setup()
  n.command("edit " .. root .. "/vault.yml")
  n.command("normal! Goextra: MARKER-typed-48")
  return root
end

local sealed = function(path)
  return { v.header(path), v.decrypt(path) }
end

local SEALED = { "$ANSIBLE_VAULT;1.1;AES256", CHANGED }

t.describe("ansible vault writes", function()
  Helpers.new_child()

  t.it(":write after some lines were written over the vault says :w! writes all of it", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("set columns=160")
    n.command("edit " .. root .. "/vault.yml")
    n.command("1write!")

    n.command("write")

    eq(
      { "ansible: vault.yml holds only the lines last written to it, so it is not saved. :w! writes all of it." },
      v.notices()
    )
  end)

  t.it(":write! saves a vault whose file holds less than the buffer since a part of it was written over it", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    v.setup()
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    n.command("1write!")

    n.command("write!")

    eq({ "$ANSIBLE_VAULT;1.1;AES256", v.SECRETS.default }, sealed(root .. "/vault.yml"))
  end)

  t.it(":write! writes the vault encrypted", function()
    v.needs_ansible()
    local root = open_changed()

    n.command("write!")

    eq(SEALED, sealed(root .. "/vault.yml"))
  end)

  t.it(":write to another file writes that file encrypted", function()
    v.needs_ansible()
    local root = open_changed()

    n.command("write " .. root .. "/copy.yml")

    eq(SEALED, sealed(root .. "/copy.yml"))
  end)

  t.it(":saveas writes the new file encrypted", function()
    v.needs_ansible()
    local root = open_changed()

    n.command("saveas " .. root .. "/renamed.yml")

    eq(SEALED, sealed(root .. "/renamed.yml"))
  end)

  t.it("writing some lines to another file writes them encrypted", function()
    v.needs_ansible()
    local root = open_changed()

    n.command("3write " .. root .. "/part.yml")

    eq({ "$ANSIBLE_VAULT;1.1;AES256", { "extra: MARKER-typed-48" } }, sealed(root .. "/part.yml"))
  end)

  t.it(":wall writes the vault encrypted", function()
    v.needs_ansible()
    local root = open_changed()

    n.command("wall")

    eq(SEALED, sealed(root .. "/vault.yml"))
  end)

  t.it(":x writes the vault encrypted", function()
    v.needs_ansible()
    local root = open_changed()
    n.command("split")

    n.command("x")

    eq(SEALED, sealed(root .. "/vault.yml"))
  end)

  t.it("appending a vault to another file writes nothing and says so", function()
    v.needs_ansible()
    local root = open_changed()
    vim.fn.writefile({ "plain: text" }, root .. "/notes.yml")

    n.command("write >> " .. root .. "/notes.yml")

    eq({ { "plain: text" }, { "ansible: a vault is not appended to another file." } }, {
      vim.fn.readfile(root .. "/notes.yml"),
      v.notices(),
    })
  end)

  t.it("a vault opened again by a session writes encrypted", function()
    v.needs_ansible()
    local root = open_changed()
    n.command("write")
    local session = root .. "/.session.vim"
    n.command("mksession " .. session)
    n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
    v.setup()
    n.command("source " .. session)
    n.command("normal! Goagain: MARKER-typed-49")

    n.command("write")

    eq({ "$ANSIBLE_VAULT;1.1;AES256", vim.list_extend(vim.deepcopy(CHANGED), { "again: MARKER-typed-49" }) }, {
      v.header(root .. "/vault.yml"),
      v.decrypt(root .. "/vault.yml"),
    })
  end)

  t.it(":write leaves a vault that changed on disk since it was read, and :write! saves over it", function()
    v.needs_ansible()
    local root = open_changed()
    n.command("set columns=160")
    vim.fn.writefile(v.VAULTS.old, root .. "/vault.yml")

    n.command("write")
    local kept = { vim.fn.readfile(root .. "/vault.yml"), n.api.nvim_get_option_value("modified", { buf = 0 }) }
    n.command("write!")

    eq({
      { v.VAULTS.old, true },
      { "ansible: vault.yml changed on disk since it was read, so it is not saved. :w! saves over it." },
      SEALED,
    }, { kept, v.notices(), sealed(root .. "/vault.yml") })
  end)
end)

local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

-- The jar's entry, its table of actions, and the sweeper of the playbooks a killed Neovim left in a project. The checks
-- of a named buffer load with the first one.
local AT_SETUP = 4

local loaded = function()
  return n.exec_lua([[
    local names = {}
    for name in pairs(package.loaded) do
      if name:match("^pantry%.ansible") then
        names[#names + 1] = name
      end
    end
    table.sort(names)
    return names
  ]])
end

local is_loaded = function(name)
  return n.exec_lua(("return package.loaded[%q] ~= nil"):format(name))
end

local described = function(lhs)
  local desc = n.exec_lua("return vim.fn.maparg(..., 'n', false, true).desc", lhs)
  return desc ~= vim.NIL and desc or nil
end

local PLAIN = { "vault_db_password: MARKER-plain-96" }

local warned = function()
  return n.exec_lua([[
    return vim.tbl_map(function(found)
      return found.message:match("^(%S+) is named like a vault")
    end, vim.diagnostic.get(0))
  ]])
end

t.describe("ansible first use", function()
  Helpers.new_child()

  t.it("setup with no Ansible buffer loads only a few small modules, and status loads none", function()
    ansible.setup({ keys = { ["<leader>ar"] = "run" } })

    local status = n.exec_lua("return require('pantry.ansible').status(80)")

    local names = loaded()
    t.ok(#names <= AT_SETUP, ("at most %d modules"):format(AT_SETUP), vim.inspect(names))
    eq({ "", false }, { status, is_loaded("pantry.ansible.run") })
  end)

  t.it("the first playbook loads the parts and maps the keys in it", function()
    local root = ansible.project({ ["site.yml"] = { "- hosts: all" } })
    ansible.setup({ keys = { ["<leader>ar"] = "run" } })

    n.command("edit " .. root .. "/site.yml")

    eq({ true, "ansible: Run the playbook or role" }, { is_loaded("pantry.ansible.project"), described("\\ar") })
  end)

  t.it(":Ansible run in a buffer that is not Ansible loads the parts and says why it cannot run", function()
    local root = ansible.project({ ["notes.txt"] = { "notes" } })
    ansible.setup()
    n.command("edit " .. root .. "/notes.txt")
    local before = is_loaded("pantry.ansible.run")

    n.command("Ansible run")

    eq({ false, true }, { before, is_loaded("pantry.ansible.run") })
    eq({ "ansible: yamlect did not name notes.txt an Ansible file." }, ansible.notices())
  end)

  t.it("the first vault loads the vault part before its file is read, and opens decrypted", function()
    v.needs_ansible()
    local root = v.project({ ["secrets"] = v.VAULTS.default })
    v.setup()
    local before = is_loaded("pantry.ansible.vault")

    n.command("edit " .. root .. "/secrets")

    v.wait_decrypted(root .. "/secrets")
    eq({ false, v.SECRETS.default, "acwrite" }, { before, v.lines(), n.api.nvim_get_option_value("buftype", {}) })
  end)

  t.it("the first vault of a folder that is not trusted loads the parts, then asks before it decrypts", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup({ trusted_folders = {} })
    local before = is_loaded("pantry.ansible.vault")

    Helpers.type_keys(":edit " .. root .. "/vault.yml<CR>")
    v.wait_for_prompt()
    local asked = n.fn.getcmdprompt()
    Helpers.type_keys("n<CR>")

    eq({ false, ansible.question(root) }, { before, asked })
    eq({ v.VAULTS.default, "", false }, {
      v.lines(),
      n.api.nvim_get_option_value("buftype", {}),
      n.exec_lua("return vim.b.pantry_ansible_vault or false"),
    })
  end)

  t.it("a yes to :Ansible trust still holds after setup runs again", function()
    v.needs_ansible()
    local root = v.project({ ["notes.txt"] = { "notes" }, ["vault.yml"] = v.VAULTS.default })
    ansible.ui()
    v.setup({ trusted_folders = {} })
    n.command("edit " .. root .. "/notes.txt")
    Helpers.type_keys(":Ansible trust<CR>")
    v.wait_for_prompt()
    Helpers.type_keys("y<CR>")

    v.setup({ trusted_folders = {} })
    Helpers.type_keys(":edit " .. root .. "/vault.yml<CR>")

    v.wait_decrypted(root .. "/vault.yml")
    eq({ "n", v.SECRETS.default }, { n.api.nvim_get_mode().mode, v.lines() })
  end)

  t.it(
    "a plain file named like a vault that is not Ansible is warned of when read, written or open at setup",
    function()
      local root = ansible.project({ ["vault"] = PLAIN, ["host_vault"] = PLAIN })
      local fresh = function()
        n.clear({ args = { "-u", "scripts/minimal_init.lua" } })
      end
      n.command("edit " .. root .. "/host_vault")
      ansible.setup()
      local open_at_setup = warned()
      fresh()
      ansible.setup()
      n.command("edit " .. root .. "/vault")
      local read = warned()
      fresh()
      ansible.setup()
      n.command("edit " .. root .. "/new_vault")
      n.api.nvim_buf_set_lines(0, 0, -1, false, PLAIN)
      n.command("write")

      eq({ { "host_vault" }, { "vault" }, { "new_vault" } }, { open_at_setup, read, warned() })
    end
  )
end)

local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local SITE = {
  "- hosts: all",
  "  tasks:",
  '    - command: "true"',
  "  handlers:",
  "    - name: reload cache",
  '      command: "true"',
}

local open = function()
  local root = ansible.project({ ["site.yml"] = SITE })
  ansible.setup()
  n.command("edit " .. root .. "/site.yml")
end

t.describe("ansible completion", function()
  Helpers.new_child()

  t.it("Ctrl-x Ctrl-o after notify completes a handler name", function()
    open()
    n.fn.cursor(3, 1)

    n.feed("o  notify: rel<C-x><C-o><Esc>")

    eq("      notify: reload cache", n.api.nvim_get_current_line())
  end)

  t.it("completions() gives the start column and the items under the cursor for another plugin", function()
    open()
    n.api.nvim_buf_set_lines(0, 3, 3, false, { "      notify: " })
    n.fn.cursor(4, 1)
    n.feed("A")

    local found = n.exec_lua("return require('pantry.ansible').completions()")

    eq({ col = 14, items = { { word = "reload cache", menu = "handler" } } }, found)
  end)

  t.it("the omnifunc the buffer had comes back when the jar turns off", function()
    local root = ansible.project({ ["site.yml"] = SITE })
    n.exec_lua("require('pantry').setup({ yamlect = {} })")
    n.command("edit " .. root .. "/site.yml")
    n.api.nvim_set_option_value("omnifunc", "syntaxcomplete#Complete", { buf = 0 })
    ansible.setup()
    local on = n.api.nvim_get_option_value("omnifunc", { buf = 0 })

    n.exec_lua("require('pantry.ansible').disable()")

    eq(
      { "v:lua.require'pantry.ansible'.omnifunc", "syntaxcomplete#Complete" },
      { on, n.api.nvim_get_option_value("omnifunc", { buf = 0 }) }
    )
  end)

  t.it("a decrypted vault gets no omnifunc, completion or diagnostics of the project", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    ansible.setup()
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    n.feed("A")

    local found = {
      n.api.nvim_get_option_value("omnifunc", { buf = 0 }),
      n.exec_lua("return require('pantry.ansible').completions()"),
      n.exec_lua("return #vim.diagnostic.get(0)"),
    }

    eq({ "", vim.NIL, 0 }, found)
  end)

  t.it("variable completion offers no name that only the decrypted text of an open vault holds", function()
    v.needs_ansible()
    local root = v.project({
      ["group_vars/all/vault.yml"] = v.VAULTS.default,
      ["group_vars/all/main.yml"] = { "vault_shown: 1" },
      ["site.yml"] = { "- hosts: all", "  tasks:", '    - debug: msg="{{ vault_ }}"' },
    })
    ansible.setup()
    n.command("edit " .. root .. "/group_vars/all/vault.yml")
    v.wait_decrypted(root .. "/group_vars/all/vault.yml")
    n.command("edit " .. root .. "/site.yml")
    n.fn.cursor(3, 28)
    n.feed("i")

    local found = n.exec_lua("return require('pantry.ansible').completions()")

    eq(
      { "vault_shown" },
      vim.tbl_map(function(item)
        return item.word
      end, found.items)
    )
  end)
end)

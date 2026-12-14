local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open_changed = function()
  local root = v.project({ ["vault.yml"] = v.VAULTS.default })
  v.setup()
  n.command("edit " .. root .. "/vault.yml")
  n.command("normal! Goextra: MARKER-typed-48")
  return root
end

t.describe("ansible vault writes", function()
  Helpers.new_child()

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
end)

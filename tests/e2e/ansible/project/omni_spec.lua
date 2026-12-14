local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("ansible omnifunc", function()
  Helpers.new_child()

  t.it("with nothing to offer, it asks a language server of the buffer that completes", function()
    local found = n.exec_lua([[
      local asked = {}
      vim.lsp.get_clients = function(filter)
        return filter.method == "textDocument/completion" and { {} } or {}
      end
      vim.lsp.omnifunc = function(findstart, base)
        asked[#asked + 1] = { findstart, base }
        return findstart == 1 and 4 or { "from_server" }
      end
      local omni = require("pantry.ansible.project.omni").new()
      local buf = vim.api.nvim_get_current_buf()
      omni.attach(buf)

      local col = omni.complete(1, "", function() end)
      local items = omni.complete(0, "fr", function() end)
      return { col, items, asked }
    ]])

    eq({ 4, { "from_server" }, { { 1, "" }, { 0, "fr" } } }, found)
  end)
end)

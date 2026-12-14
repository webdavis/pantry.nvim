local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.input")
end

t.describe("keytools input adapter", function()
  t.it("reads the next typed key in the written form of the key table", function()
    local input = make_sut()
    vim.api.nvim_feedkeys(vim.keycode("<C-w> "), "n", false)

    local keys = { input.read_key(), input.read_key() }

    t.eq({ "<C-W>", "<Space>" }, keys)
  end)
end)

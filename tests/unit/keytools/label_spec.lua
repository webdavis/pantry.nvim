local t = require("test.testutil")

local make_sut = function(symbols)
  return require("pantry.keytools.label").new(symbols)
end

t.describe("keytools key label", function()
  t.it("writes space, enter, tab, backspace and escape as symbols", function()
    local label = make_sut(true)

    t.eq(
      { "␣", "↵", "⇥", "⌫", "⎋", "a" },
      vim.tbl_map(label, { "<Space>", "<CR>", "<Tab>", "<BS>", "<Esc>", "a" })
    )
  end)
end)

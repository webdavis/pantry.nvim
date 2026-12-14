local t = require("test.testutil")

local make_sut = function(symbols)
  return require("pantry.keytools.core.popup.label").new(symbols)
end

t.describe("keytools key label", function()
  t.it("writes space, enter, tab, backspace and escape as symbols", function()
    local label = make_sut(true)

    t.eq(
      { "␣", "↵", "⇥", "⌫", "⎋", "a" },
      vim.tbl_map(label, { "<Space>", "<CR>", "<Tab>", "<BS>", "<Esc>", "a" })
    )
  end)

  t.it("writes a control chord's letter in lower case unless the chord has shift", function()
    local label = make_sut(true)

    t.eq({ "⌃g", "⌃⇧g" }, vim.tbl_map(label, { "<C-G>", "<C-S-g>" }))
  end)

  t.it("writes control, alt, shift and command chords with symbols, and keeps a name with no symbol", function()
    local label = make_sut(true)

    t.eq(
      { "⌃x", "⌥x", "⌥x", "⇧⇥", "⌃⇧↵", "⌘s", "⌃F5", "<F5>" },
      vim.tbl_map(label, { "<C-X>", "<M-x>", "<A-x>", "<S-Tab>", "<C-S-CR>", "<D-s>", "<C-F5>", "<F5>" })
    )
  end)

  t.it("takes the symbol of any key or modifier from the table given, whatever its case, keeping the others", function()
    local label = make_sut({ Space = "SPC", ["c-"] = "^" })

    t.eq({ "SPC", "^x", "↵" }, vim.tbl_map(label, { "<Space>", "<C-X>", "<CR>" }))
  end)

  t.it("writes every key as Neovim names it when symbols are off", function()
    local label = make_sut(false)

    t.eq({ "<Space>", "<C-X>", "a" }, vim.tbl_map(label, { "<Space>", "<C-X>", "a" }))
  end)
end)

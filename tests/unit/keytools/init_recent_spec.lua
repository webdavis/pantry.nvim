local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

t.describe("keytools jar typed keys", function()
  t.after_each(function()
    make_sut().disable()
  end)

  t.it("lists what the typed keys ran, newest first", function()
    local keytools = make_sut()
    vim.keymap.set("n", "<C-q>h", function() end, { desc = "History" })
    keytools.setup({})

    vim.api.nvim_feedkeys(vim.keycode("<C-q>hj"), "xt", false)

    local entries = keytools.history()
    vim.keymap.del("n", "<C-q>h")
    t.eq(
      { { "j", true }, { "<C-Q>h", true, "History" } },
      { { entries[1].keys, entries[1].matched }, { entries[2].keys, entries[2].matched, entries[2].desc } }
    )
  end)

  t.it("stops keeping typed keys when it is disabled", function()
    local keytools = make_sut()
    keytools.setup({})
    vim.api.nvim_feedkeys("j", "xt", false)

    keytools.disable()
    vim.api.nvim_feedkeys("k", "xt", false)

    t.eq(
      { "j" },
      vim.tbl_map(function(entry)
        return entry.keys
      end, keytools.history())
    )
  end)
end)

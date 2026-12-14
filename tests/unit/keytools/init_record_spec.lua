local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

local mapped = {}

local recorded_keys = function()
  return vim.tbl_map(function(set)
    return set.mode .. " " .. set.keys
  end, require("pantry.keytools.adapters.recorder").sets())
end

local map = function(lhs, rhs, desc)
  vim.keymap.set("t", lhs, rhs, { desc = desc })
  mapped[lhs] = true
end

t.describe("keytools jar recording", function()
  t.after_each(function()
    make_sut().disable()
    for lhs in pairs(mapped) do
      vim.keymap.del("t", lhs)
    end
    mapped = {}
  end)

  t.it("records the mapping sets made after setup when record is on", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" }, record = true })

    map("<C-q>s", "s", "Set")

    t.eq({ "t <C-Q>s" }, recorded_keys())
  end)

  t.it("starts the record with the mappings that existed at setup", function()
    local keytools = make_sut()
    map("<C-q>e", "e", "Existing")
    keytools.setup({ modes = { "t" }, record = true })

    map("<C-q>e", "f", "Again")

    t.eq({ "t <C-Q>e", "t <C-Q>e" }, recorded_keys())
  end)

  t.it("stops recording on disable", function()
    local keytools = make_sut()
    local original = vim.api.nvim_set_keymap
    keytools.setup({ record = true })

    keytools.disable()

    t.eq(true, vim.api.nvim_set_keymap == original)
  end)

  t.it("records each set once after setup runs again", function()
    local keytools = make_sut()
    keytools.setup({ modes = { "t" }, record = true })
    keytools.setup({ modes = { "t" }, record = true })

    map("<C-q>s", "s", "Set")

    t.eq({ "t <C-Q>s" }, recorded_keys())
  end)
end)

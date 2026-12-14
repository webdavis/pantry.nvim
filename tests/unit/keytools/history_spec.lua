local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.history")
end

local typed = function(mode, keys)
  return vim.tbl_map(function(key)
    return { key = key, mode = mode }
  end, keys)
end

local lookup = {
  n = {
    ["<Space>g"] = { desc = "Git", owner = "config" },
    ["<Space>gb"] = { desc = "Blame", owner = "config" },
    j = { desc = "down", owner = "neovim" },
  },
}

t.describe("keytools history", function()
  t.it("takes the longest keys that run a mapping, newest first", function()
    local history = make_sut()

    local entries = history.of(typed("n", { "<Space>", "g", "b", "j" }), lookup)

    t.eq({
      { mode = "n", keys = "j", desc = "down", owner = "neovim", matched = true },
      { mode = "n", keys = "<Space>gb", desc = "Blame", owner = "config", matched = true },
    }, entries)
  end)

  t.it("keeps a key that starts nothing known as an entry that matched nothing", function()
    local history = make_sut()

    local entries = history.of(typed("n", { "Q", "j" }), lookup)

    t.eq({ "j", "Q", false }, { entries[1].keys, entries[2].keys, entries[2].matched })
  end)
end)

local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.recent")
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

  t.it("looks each sequence up in the mode Neovim was in at its first key", function()
    local history = make_sut()
    local modes = {
      o = { iw = { desc = "inner word" } },
      x = { iw = { desc = "select inner word" } },
      i = { ["<C-W>"] = { desc = "delete word" } },
    }
    local keys = vim.list_extend(typed("no", { "i", "w" }), typed("V", { "i", "w" }))

    local entries = history.of(vim.list_extend(keys, typed("i", { "<C-W>" })), modes)

    t.eq(
      { "i delete word", "x select inner word", "o inner word" },
      vim.tbl_map(function(entry)
        return entry.mode .. " " .. entry.desc
      end, entries)
    )
  end)
end)

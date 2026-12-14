local t = require("test.testutil")
local key_table = require("pantry.keytools.key_table")

local make_sut = function()
  return require("pantry.keytools.prefixes")
end

local record = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys }, fields or {})
end

t.describe("keytools prefixes", function()
  t.it("lists every first key that has something after it in one mode", function()
    local prefixes = make_sut()
    local keys = key_table.new({
      record("n", { "<Space>", "a" }, { id = "a" }),
      record("n", { "g", "g" }),
      record("n", { "x" }),
      record("x", { "i", "w" }),
    })

    local found = prefixes.of(keys, "n", {})

    t.eq({ "<Space>", "g" }, found)
  end)

  t.it("skips Neovim's own keys that take any character, and keeps the groups Neovim writes as taking one", function()
    local prefixes = make_sut()
    local keys = key_table.new({
      record("n", { "q" }, { arg = "0-9a-zA-Z" }),
      record("n", { "q", ":" }),
      record("n", { "g" }, { arg = "char" }),
      record("n", { "g", "g" }),
      record("n", { "y" }, { arg = "motion" }),
      record("n", { "y", "y" }),
    })

    local found = prefixes.of(keys, "n", {})

    t.eq({ "g", "y" }, found)
  end)
end)

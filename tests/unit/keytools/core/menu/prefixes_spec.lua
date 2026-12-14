local t = require("test.testutil")
local core_keys = require("pantry.keytools.core.keys")

local make_sut = function()
  return require("pantry.keytools.core.menu.prefixes")
end

local record = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys }, fields or {})
end

t.describe("keytools prefixes", function()
  t.it("lists every first key that has something after it in one mode", function()
    local prefixes = make_sut()
    local keys = core_keys.table({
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
    local keys = core_keys.table({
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

  t.it("skips the keys the user excludes and keys nobody can type", function()
    local prefixes = make_sut()
    local keys = core_keys.table({
      record("n", { "g", "g" }),
      record("n", { "z", "z" }),
      record("n", { "<Plug>", "(", "a", ")" }, { id = "p" }),
      record("n", { "<SNR>", "1", "_" }, { id = "s" }),
    })

    local found = prefixes.of(keys, "n", { "z" })

    t.eq({ "g" }, found)
  end)
end)

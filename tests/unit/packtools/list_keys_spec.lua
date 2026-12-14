local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.list")
end

local lhs_and_modes = function(entry)
  return vim.tbl_map(function(key)
    return { key.lhs, key.mode }
  end, entry.keys)
end

t.describe("packtools list keys", function()
  t.it("keeps a key with the first entry that claims it in a mode, and names both plugins", function()
    local list = make_sut()

    local entries, problems = list.check({
      { src = "a/keyed.nvim", keys = { { ",c", "<Plug>(A)" } } },
      { src = "a/used.nvim", keys = { { ",c", "<Plug>(B)", mode = { "n", "x" } }, { ",u", "<Plug>(U)" } } },
    })

    t.eq({ { { ",c", { "n" } } }, { { ",c", { "x" } }, { ",u", { "n" } } } }, {
      lhs_and_modes(entries[1]),
      lhs_and_modes(entries[2]),
    })
    t.eq({
      { plugin = "used.nvim", field = "keys", message = "key ,c in mode n is already taken by keyed.nvim" },
    }, problems)
  end)
end)

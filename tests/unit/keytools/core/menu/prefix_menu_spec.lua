local t = require("test.testutil")

local records = {
  n = { { mode = "n", keys = { "g", "g" }, id = "a" }, { mode = "n", keys = { "z", "z" }, id = "b" } },
  i = { { mode = "i", keys = { "<C-X>", "a" }, id = "c" } },
  x = { { mode = "x", keys = { "g", "c" }, id = "d" } },
}

local make_sut = function(options, value_prefixes)
  return require("pantry.keytools.core.menu.prefix_menu").new({
    records = function(mode)
      return records[mode] or {}
    end,
    typed = function(written)
      return written
    end,
    values = { prefixes = value_prefixes or {} },
  }, vim.tbl_extend("force", { groups = {}, icons = {}, exclude = {} }, options))
end

t.describe("keytools prefix menu", function()
  t.it("lists the prefixes of the menu's own modes, leaving out the keys the user excludes", function()
    local menu = make_sut({ modes = { "n", "i", "x" }, exclude = { "z" } })

    local found = menu.prefixes()

    t.eq({ { mode = "n", key = "g" }, { mode = "x", key = "g" } }, found)
  end)

  t.it("adds the keys that open a menu of live values in any mode, leaving out the keys the user excludes", function()
    local menu = make_sut({ modes = { "n" }, exclude = { "g", "z", "'" } }, {
      { mode = "n", key = '"' },
      { mode = "i", key = "<C-R>" },
      { mode = "n", key = "'" },
    })

    local found = menu.prefixes()

    t.eq({ { mode = "n", key = '"' }, { mode = "i", key = "<C-R>" } }, found)
  end)
end)

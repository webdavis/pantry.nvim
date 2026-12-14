local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local mapping, own = Reader.mapping, Reader.own

local parts_shown = function(records, typed)
  local shown = {}
  local key_table = require("pantry.keytools.core.keys").table(records)
  local show = function(rows)
    shown[#shown + 1] = vim.tbl_map(function(row)
      return row.key .. " " .. tostring(row.part)
    end, rows)
  end
  local reader = Reader.make_sut(records, typed, {
    key_table = function(mode)
      return {
        follow = function(prefix)
          return key_table.follow(mode, prefix, 1)
        end,
      }
    end,
    show = show,
    show_after = function(_, rows)
      show(rows)
      return function() end
    end,
  })
  reader.follow("n", nil)
  return shown
end

local LSP_UNDER_G = {
  own("n", { "g", "g" }),
  mapping("n", { "g", "d" }, { buffer = 1 }),
  mapping("n", { "g", "%" }, { from_neovim = true }),
  mapping("n", { "Y" }, { from_neovim = true }),
}

t.describe("keytools reader parts", function()
  t.it("puts a group in the user's part when one key under it is the user's, keys from Neovim in its part", function()
    local shown = parts_shown(LSP_UNDER_G, { "<Esc>" })

    t.eq({ "Y neovim", "g yours" }, shown[1])
  end)

  t.it("splits a group opened from the menu of every key into the same parts", function()
    local shown = parts_shown(LSP_UNDER_G, { "g", "<Esc>" })

    t.eq({ "% neovim", "d file", "g neovim" }, shown[2])
  end)

  t.it("puts a labelled key in the user's part, though no mapping runs it", function()
    local shown = parts_shown({ own("n", { "g", "g" }), own("n", { "g", "z" }, { label = true }) }, { "<Esc>" })

    t.eq({ "g yours" }, shown[1])
  end)
end)

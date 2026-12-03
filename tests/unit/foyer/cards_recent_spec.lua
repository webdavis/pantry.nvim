local t = require("test.testutil")
local eq = t.eq

t.describe("foyer cards recent", function()
  local texts = function(lines)
    return vim.tbl_map(function(line)
      return table.concat(vim.tbl_map(function(segment)
        return segment[1]
      end, line.segments))
    end, lines)
  end

  t.it("a recent file shows its path and no time, since only the time it last changed is known", function()
    local rows = {
      { label = "6", directory = "lua/config/", name = "keymaps.lua", age = 86400 + 60 },
      { label = "7", directory = "", name = "README.md", age = 8 * 86400 },
    }
    local card = require("pantry.foyer.cards.recent").card({ recent = rows }, {}, 50)
    eq({
      "╭─ Recent in this project " .. string.rep("─", 23) .. "╮",
      "│  6  lua/config/keymaps.lua" .. string.rep(" ", 20) .. " │",
      "│  7  README.md" .. string.rep(" ", 33) .. " │",
      "╰" .. string.rep("─", 48) .. "╯",
    }, texts(require("pantry.foyer.card").draw(card, 50)))
  end)

  t.it("there is no recent card with no recent file", function()
    eq(nil, require("pantry.foyer.cards.recent").card({ recent = {} }, {}, 60))
  end)
end)

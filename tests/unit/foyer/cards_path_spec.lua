local t = require("test.testutil")
local eq = t.eq

t.describe("foyer cards path", function()
  local row = { path = "/work/pantry/lua/one.lua", directory = "lua/", name = "one.lua" }

  t.it("the icon function gives a glyph and its highlight before the path", function()
    local icon = function(path)
      return path:match("%.lua$") and "λ", "Special"
    end
    eq({
      { "λ ", "Special" },
      { "lua/", "PantryFoyerDirectory" },
      { "one.lua", "PantryFoyerName" },
    }, require("pantry.foyer.cards.path").segments(row, { icon = icon }, 20))
    eq({
      { "lua/", "PantryFoyerDirectory" },
      { "one.lua", "PantryFoyerName" },
    }, require("pantry.foyer.cards.path").segments(row, {}, 20))
  end)
end)

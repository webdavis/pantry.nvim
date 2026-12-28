local t = require("test.testutil")
local eq = t.eq

t.describe("foyer fit", function()
  local fit = function()
    return require("pantry.foyer.fit")
  end

  t.it("a path gives up whole folders from the left before its file name", function()
    eq("lua/plugins/pantry.lua", fit().path("lua/plugins/pantry.lua", 30))
    eq("…/plugins/pantry.lua", fit().path("lua/plugins/pantry.lua", 20))
    eq("…/pantry.lua", fit().path("lua/plugins/pantry.lua", 19))
    eq("…try.lua", fit().path("lua/plugins/pantry.lua", 8))
    eq("node_modules/", fit().path("node_modules/", 13))
  end)

  t.it("a path with no room left is dropped", function()
    eq("", fit().path("a/b.lua", 0))
  end)

  t.it("a line of segments is cut to its room, the cut segment ending in an ellipsis", function()
    local segments = { { "  " }, { "dotfiles", "Title" }, { " main", "Branch" } }
    eq(segments, fit().segments(segments, 20))
    eq({ { "  " }, { "dotf…", "Title" } }, fit().segments(segments, 7))
    eq({ { "  " } }, fit().segments(segments, 2))
  end)
end)

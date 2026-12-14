local t = require("test.testutil")
local eq = t.eq

t.describe("foyer fit", function()
  local fit = function()
    return require("pantry.foyer.fit")
  end

  t.it("text too long for its room loses its left end behind an ellipsis, counted in cells", function()
    eq("~/workspaces/dotfiles", fit().left("~/workspaces/dotfiles", 30))
    eq("…/dotfiles", fit().left("~/workspaces/dotfiles", 10))
    eq("…語/dotfiles", fit().left("~/日本語/dotfiles", 12))
    eq("…/dotfiles", fit().left("~/日本語/dotfiles", 11))
  end)

  t.it("text too long for its room loses its end behind an ellipsis, counted in cells", function()
    eq("Write the docs", fit().right("Write the docs", 30))
    eq("Write th…", fit().right("Write the docs", 9))
    eq("日本語…", fit().right("日本語のタスク", 8))
  end)

  t.it("a path gives up whole folders from the left before its file name", function()
    eq("lua/plugins/pantry.lua", fit().path("lua/plugins/pantry.lua", 30))
    eq("…/plugins/pantry.lua", fit().path("lua/plugins/pantry.lua", 20))
    eq("…/pantry.lua", fit().path("lua/plugins/pantry.lua", 19))
    eq("…try.lua", fit().path("lua/plugins/pantry.lua", 8))
    eq("node_modules/", fit().path("node_modules/", 13))
  end)

  t.it("text with no room left is dropped", function()
    eq({ "", "", "" }, { fit().left("dotfiles", 0), fit().right("dotfiles", -3), fit().path("a/b.lua", 0) })
  end)

  t.it("a line of segments is cut to its room, the cut segment ending in an ellipsis", function()
    local segments = { { "  " }, { "dotfiles", "Title" }, { " main", "Branch" } }
    eq(segments, fit().segments(segments, 20))
    eq({ { "  " }, { "dotf…", "Title" } }, fit().segments(segments, 7))
    eq({ { "  " } }, fit().segments(segments, 2))
  end)
end)

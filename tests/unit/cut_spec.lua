local cut = require("pantry.cut")
local t = require("test.testutil")
local eq = t.eq

t.describe("cut", function()
  t.it("text too long for its room loses its left end behind an ellipsis, counted in cells", function()
    eq("~/workspaces/dotfiles", cut.left("~/workspaces/dotfiles", 30))
    eq("…/dotfiles", cut.left("~/workspaces/dotfiles", 10))
    eq("…語/dotfiles", cut.left("~/日本語/dotfiles", 12))
    eq("…/dotfiles", cut.left("~/日本語/dotfiles", 11))
  end)

  t.it("text too long for its room loses its end behind an ellipsis, counted in cells", function()
    eq("Write the docs", cut.right("Write the docs", 30))
    eq("Write th…", cut.right("Write the docs", 9))
    eq("日本語…", cut.right("日本語のタスク", 8))
  end)

  t.it("text with no room left is dropped", function()
    eq({ "", "" }, { cut.left("dotfiles", 0), cut.right("dotfiles", -3) })
  end)
end)

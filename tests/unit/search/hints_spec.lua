local t = require("test.testutil")
local hints = require("pantry.search.hints")
local eq = t.eq

t.describe("search hints", function()
  local place = { current = 4, before = 3, upto = 4 }

  t.it("a match below the cursor shows how many n reach it", function()
    eq("↓ 1n", hints.text(5, place, true))
    eq("↓ 3n", hints.text(7, place, true))
  end)

  t.it("a match above the cursor shows how many N reach it", function()
    eq("↑ 1N", hints.text(3, place, true))
    eq("↑ 3N", hints.text(1, place, true))
  end)

  t.it("the match the cursor is on has no hint", function()
    eq(nil, hints.text(4, place, true))
  end)

  t.it("after a backward search n goes up and N goes down", function()
    eq("↑ 1n", hints.text(3, place, false))
    eq("↓ 3N", hints.text(7, place, false))
  end)
end)

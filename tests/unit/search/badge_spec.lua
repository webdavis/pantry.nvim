local t = require("test.testutil")
local badge = require("pantry.search.badge")
local eq = t.eq

t.describe("search badge", function()
  t.it("the badge is the index and the total with room around them", function()
    local view = { matches = { {}, {}, {}, {}, {} }, place = { current = 4 } }
    eq(" 4 / 5 ", badge.text(view))
  end)
end)

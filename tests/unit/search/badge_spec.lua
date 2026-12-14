local t = require("test.testutil")
local badge = require("pantry.search.badge")
local eq = t.eq

t.describe("search badge", function()
  t.it("the badge is the same count as the status, with room around it", function()
    local view = { matches = { {}, {}, {}, {}, {} }, place = { current = 4 } }
    eq(" 4/5 ", badge.text(view))
  end)
end)

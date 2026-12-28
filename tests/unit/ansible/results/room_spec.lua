local t = require("test.testutil")
local room = require("pantry.ansible.results.core.room")
local eq = t.eq

t.describe("ansible badge room", function()
  t.it("leaves the cells after the text, less one, for the badge", function()
    eq(29, room(40, 10, false))
  end)

  t.it("a wrapped long line measures from its last screen row", function()
    eq(29, room(40, 50, true))
  end)

  t.it("a wrapped line that fills its last screen row leaves no room", function()
    eq(-1, room(40, 80, true))
  end)

  t.it("an unwrapped long line leaves no room", function()
    eq(-11, room(40, 50, false))
  end)
end)

local t = require("test.testutil")
local room = require("pantry.room")
local eq = t.eq

t.describe("room after a line", function()
  t.it("the room after a wrapped line is what its last screen row leaves past the end of line cell", function()
    eq(79, room(0, 80, true, 0))
    eq(69, room(10, 80, true, 0))
    eq(-1, room(80, 80, true, 0))
    eq(74, room(85, 80, true, 0))
  end)

  t.it("the room after an unwrapped line counts from the first column on screen", function()
    eq(69, room(10, 80, false, 0))
    eq(74, room(85, 80, false, 80))
    eq(79, room(10, 80, false, 20))
  end)
end)

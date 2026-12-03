local t = require("test.testutil")
local Helpers = require("tests.helpers")
local j = Helpers.jumping()
local eq = t.eq

local conflict = {
  "a",
  "<<<<<<< HEAD",
  "ours",
  "=======",
  "theirs",
  ">>>>>>> branch",
  "b",
}

t.describe("jumps conflicts", function()
  Helpers.jumps_child()

  t.it("[n goes back to the previous marker", function()
    j.open("text", conflict)
    j.at(7)
    eq(6, j.press("[n"))
  end)

  t.it("<C-o> returns to where ]n started", function()
    j.open("text", conflict)
    j.at(1)
    j.press("]n")
    eq(1, j.press("<C-o>"))
  end)
end)

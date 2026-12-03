local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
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

  t.it("]n stops on each conflict marker in turn", function()
    j.open("text", conflict)
    j.at(1)
    eq(2, j.press("]n"))
    eq(4, j.press("]n"))
    eq(6, j.press("]n"))
  end)

  t.it("[n goes back to the previous marker", function()
    j.open("text", conflict)
    j.at(7)
    eq(6, j.press("[n"))
    eq(4, j.press("[n"))
  end)

  t.it("a count skips markers", function()
    j.open("text", conflict)
    j.at(1)
    eq(6, j.press("3]n"))
  end)

  t.it("]n stays put past the last marker", function()
    j.open("text", conflict)
    j.at(6)
    eq(6, j.press("]n"))
  end)

  t.it("<C-o> returns to where ]n started", function()
    j.open("text", conflict)
    j.at(1)
    j.press("]n")
    eq(1, j.press("<C-o>"))
  end)

  t.it("]n stops on the zdiff3 base marker", function()
    j.open("text", { "a", "<<<<<<< HEAD", "ours", "||||||| base", "old", "=======", "theirs", ">>>>>>> branch" })
    j.at(2)
    eq(4, j.press("]n"))
    eq(6, j.press("]n"))
    eq(4, j.press("[n"))
  end)

  t.it("markers that do not start the line are ignored", function()
    j.open("text", { "a", "  <<<<<<< HEAD", "b", ">>>>>>> branch" })
    j.at(1)
    eq(4, j.press("]n"))
  end)
end)

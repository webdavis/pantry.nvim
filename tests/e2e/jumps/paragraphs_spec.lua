local t = require("test.testutil")
local Helpers = require("tests.helpers")
local j = Helpers.jumping()
local e = Helpers.editing()
local eq = t.eq

local paragraphs = { "a", "b", "", "c", "d", "", "e" }

t.describe("jumps paragraphs", function()
  Helpers.jumps_child()

  t.it("]P goes to the blank line after the paragraph", function()
    j.open("lua", paragraphs)
    j.at(1)
    eq(3, j.press("]P"))
    eq(6, j.press("]P"))
  end)

  t.it("[P goes to the blank line before the paragraph", function()
    j.open("lua", paragraphs)
    j.at(7)
    eq(6, j.press("[P"))
    eq(3, j.press("[P"))
  end)

  t.it("a count moves over several paragraphs", function()
    j.open("lua", paragraphs)
    j.at(1)

    local target = j.press("2]P")

    eq(6, target)
  end)

  t.it("visual ]P extends the selection to the paragraph end", function()
    j.open("lua", paragraphs)
    j.at(1)
    j.press("V]Pd")
    eq({ "c", "d", "", "e" }, e.buffer())
  end)

  t.it("d]P deletes to the paragraph end", function()
    j.open("lua", paragraphs)
    j.at(4)
    j.press("d]P")
    eq({ "a", "b", "", "", "e" }, e.buffer())
  end)
end)

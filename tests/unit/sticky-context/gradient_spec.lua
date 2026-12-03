local t = require("test.testutil")
local gradient = require("tests.helpers.sticky_layers")("present.gradient")

local BLUE, MAUVE, PEACH = 0x0000ff, 0x800080, 0xff8000

t.describe("sticky-context gradient", function()
  t.it("starts at the first colour and ends at the last", function()
    local colours = gradient.across({ BLUE, PEACH }, 2)

    t.eq({ BLUE, PEACH }, colours)
  end)

  t.it("blends two colours evenly between them", function()
    local colours = gradient.across({ 0x000000, 0x204060 }, 3)

    t.eq({ 0x000000, 0x102030, 0x204060 }, colours)
  end)

  t.it("passes through each colour between the first and the last", function()
    local colours = gradient.across({ BLUE, MAUVE, PEACH }, 5)

    t.eq({ BLUE, 0x4000c0, MAUVE, 0xc04040, PEACH }, colours)
  end)

  t.it("gives a single step the first colour", function()
    t.eq({ BLUE }, gradient.across({ BLUE, PEACH }, 1))
  end)
end)

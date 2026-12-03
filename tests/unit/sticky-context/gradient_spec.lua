local t = require("test.testutil")
local gradient = require("pantry.sticky-context.present.gradient")

local BLUE, MAUVE, PEACH = 0x0000ff, 0x800080, 0xff8000

t.describe("sticky-context gradient", function()
  t.it("starts at the first colour and ends at the last", function()
    local colours = gradient.across({ BLUE, PEACH }, 2)

    t.eq({ BLUE, PEACH }, colours)
  end)
end)

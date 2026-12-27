local t = require("test.testutil")
local shade = require("tests.helpers.sticky_layers")("present.shade")

t.describe("sticky-context shade", function()
  t.it("turns a dark blue background into a greyish black", function()
    t.eq(0x19191b, shade.header(0x24273a, false))
  end)

  t.it("turns a light background into a greyer, slightly darker one", function()
    t.eq(0xe7e8e9, shade.header(0xeff1f5, true))
  end)

  t.it("lifts the fact band one step off the header, lighter on dark and darker on light", function()
    t.eq({ 0x252528, 0xdadbdd }, { shade.band(0x19191b, false), shade.band(0xe7e8e9, true) })
  end)

  t.it("picks the nearest of the 256 terminal colours, grey or not", function()
    t.eq({ 234, 235, 196, 255 }, {
      shade.terminal(0x19191b),
      shade.terminal(0x252528),
      shade.terminal(0xff0000),
      shade.terminal(0xeeeeee),
    })
  end)

  t.it("moves the terminal band a grey step on when it would match the text or the header", function()
    t.eq({ 233, 235 }, { shade.terminal_layers(234, 0x121212, 0x1c1c1c, false) })
    t.eq({ 253, 252 }, { shade.terminal_layers(254, 0xdadada, 0xe4e4e4, true) })
  end)
end)

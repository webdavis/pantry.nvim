local t = require("test.testutil")

t.describe("keytools colour mix", function()
  t.it("mixes each channel of a colour toward the background by the given strength, rounding", function()
    local mix = require("pantry.keytools.colour_mix").mix

    t.eq(
      { 0xffffff, 0x8a8b8d, 0x14161b, 0xcbcccd },
      {
        mix(0xffffff, 0x14161b, 100),
        mix(0xffffff, 0x14161b, 50),
        mix(0xffffff, 0x14161b, 0),
        mix(0xffffff, 0x14161b, 78),
      }
    )
  end)
end)

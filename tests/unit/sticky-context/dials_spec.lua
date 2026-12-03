local t = require("test.testutil")
local Dials = require("pantry.sticky-context.core.dials")

local make_sut = function(heights)
  return Dials.new(heights or { default = 4 })
end

t.describe("sticky-context dials", function()
  t.it("starts a file at the default height", function()
    local sut = make_sut({ default = 4 })

    t.eq(4, sut.height("a.lua", "lua"))
  end)

  t.it("starts a file at the height set for its filetype", function()
    local sut = make_sut({ default = 4, json = 6 })

    t.eq(6, sut.height("a.json", "json"))
  end)
end)

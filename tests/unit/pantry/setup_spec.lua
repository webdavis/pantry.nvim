local t = require("test.testutil")
local pantry = require("pantry")

local JAR = "pantry.stand_in"

t.describe("pantry.setup", function()
  t.after_each(function()
    package.loaded[JAR] = nil
    pantry.enabled.stand_in = nil
  end)

  t.it("turns off a jar that has no disable without an error", function()
    package.loaded[JAR] = { setup = function() end }
    pantry.setup({ stand_in = {} })

    pantry.setup({ stand_in = { enabled = false } })

    t.eq(nil, pantry.enabled.stand_in)
  end)
end)

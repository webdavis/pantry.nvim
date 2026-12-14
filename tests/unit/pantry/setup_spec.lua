local t = require("test.testutil")
local pantry = require("pantry")

local NAMES = { "stand_in" }

local stand_in = function(name, jar)
  package.loaded["pantry." .. name] = jar
end

t.describe("pantry.setup", function()
  t.after_each(function()
    for _, name in ipairs(NAMES) do
      package.loaded["pantry." .. name] = nil
      pantry.enabled[name] = nil
    end
  end)

  t.it("turns off a jar that has no disable without an error", function()
    stand_in("stand_in", { setup = function() end })
    pantry.setup({ stand_in = {} })

    pantry.setup({ stand_in = { enabled = false } })

    t.eq(nil, pantry.enabled.stand_in)
  end)
end)

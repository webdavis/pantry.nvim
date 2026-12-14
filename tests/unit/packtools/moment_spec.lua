local t = require("test.testutil")

local moment = require("pantry.packtools.adapters.moment")

t.describe("packtools moment", function()
  t.after_each(function()
    moment.stop()
  end)

  t.it("runs at once with no screen, so a command given with -c sees the late plugins", function()
    local runs = 0

    moment.arm(function()
      runs = runs + 1
    end)

    t.eq(1, runs)
  end)
end)

local t = require("test.testutil")

local keys = require("pantry.packtools.core.keys")

t.describe("packtools keys given again after a load", function()
  t.it("leaves operator-pending mode and gives the register, count, operator and forced motion again", function()
    t.eq({ "<Esc>", '"a2dV' }, { keys.prefix("noV", 2, "a", "d") })
  end)
end)

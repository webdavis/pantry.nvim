local t = require("test.testutil")

local sourcing = require("pantry.packtools.core.sourcing")

t.describe("packtools sourcing", function()
  t.it("leaves a late plugin's ftdetect to Neovim's startup when there is no screen", function()
    t.eq(false, sourcing.detects({ when = "late" }, true, false))
  end)
end)

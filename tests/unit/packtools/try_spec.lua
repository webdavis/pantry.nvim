local t = require("test.testutil")
local try = require("pantry.packtools.core.try")

t.describe("packtools try", function()
  t.it("gives a problem row for an address it cannot read", function()
    t.eq(
      { problem = { plugin = "not an address", field = "src", message = "is neither owner/repo nor an address" } },
      try.plan("not an address")
    )
  end)
end)

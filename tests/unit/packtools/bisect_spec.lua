local t = require("test.testutil")
local bisect = require("pantry.packtools.core.bisect")

t.describe("packtools bisect halving", function()
  t.it("rolls back the first half of the suspects, rounding up", function()
    t.eq({ { "a", "b" }, { "a" } }, { bisect.rolled({ "a", "b", "c" }), bisect.rolled({ "a" }) })
  end)
end)

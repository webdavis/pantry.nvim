local t = require("test.testutil")
local bisect = require("pantry.packtools.core.bisect")

t.describe("packtools bisect halving", function()
  t.it("rolls back the first half of the suspects, rounding up", function()
    t.eq({ { "a", "b" }, { "a" } }, { bisect.rolled({ "a", "b", "c" }), bisect.rolled({ "a" }) })
  end)

  t.it("suspects only the rolled-back half when the problem went away", function()
    t.eq({ "a", "b" }, bisect.narrow({ "a", "b", "c" }, "good"))
  end)

  t.it("suspects only the half left updated when the problem stayed", function()
    t.eq({ "c" }, bisect.narrow({ "a", "b", "c" }, "bad"))
  end)
end)

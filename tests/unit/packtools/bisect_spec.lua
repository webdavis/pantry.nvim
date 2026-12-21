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

  t.it("moves only the plugins whose held-back state changes, each to the revision it now needs", function()
    local records = { a = { from = "a1", to = "a2" }, b = { from = "b1", to = "b2" }, c = { from = "c1", to = "c2" } }

    t.eq({
      { plugin = "b", from = "b1", to = "b2" },
      { plugin = "c", from = "c2", to = "c1" },
    }, bisect.moves(records, { "a", "b" }, { "a", "c" }))
  end)
end)

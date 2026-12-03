local t = require("test.testutil")
local status = require("pantry.search.status")
local eq = t.eq

t.describe("search status", function()
  t.it("the status is the index and the total, or empty without a search", function()
    local view = { matches = { {}, {}, {} }, place = { current = 2 } }
    eq("2/3", status.text(view))
    eq("", status.text(nil))
  end)

  t.it("publishes only when the status text changes", function()
    local fired = 0
    local publish = status.new(function()
      fired = fired + 1
    end)

    publish("2/3")
    publish("2/3")
    publish("")

    eq(2, fired)
  end)
end)

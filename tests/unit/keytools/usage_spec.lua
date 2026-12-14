local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.usage")
end

t.describe("keytools usage", function()
  t.it("counts the uses of a key in the last days only, today included", function()
    local usage = make_sut()
    local days = { ["2026-12-14"] = 2, ["2026-11-15"] = 3, ["2026-11-14"] = 7 }

    local uses = usage.uses(days, "2026-12-14", 30)

    t.eq(5, uses)
  end)
end)

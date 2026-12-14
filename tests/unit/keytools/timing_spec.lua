local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.timing")
end

t.describe("keytools timing", function()
  t.it("shows the list at once after the leader", function()
    local timing = make_sut()

    local when = timing.of("n", { "<Space>" }, "<Space>")

    t.eq("now", when)
  end)
end)

local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.menu.timing")
end

t.describe("keytools timing", function()
  t.it("shows the list at once after the leader", function()
    local timing = make_sut()

    local when = timing.of("n", { "<Space>" }, "<Space>")

    t.eq("now", when)
  end)

  t.it("shows the list at once after two keys, such as yi", function()
    local timing = make_sut()

    local when = timing.of("n", { "y", "i" }, "<Space>")

    t.eq("now", when)
  end)

  t.it("waits for the pause after one key that is not the leader, such as g", function()
    local timing = make_sut()

    local when = timing.of("n", { "g" }, "<Space>")

    t.eq("pause", when)
  end)
end)

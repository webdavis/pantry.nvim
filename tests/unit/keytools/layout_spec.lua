local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.layout")
end

t.describe("keytools popup layout", function()
  t.it("starts with the keys pressed so far and the current group's name", function()
    local layout = make_sut()

    local shown = layout.of({}, { "<Space>", "g" }, "git")

    t.eq({
      { " " },
      { "<Space>", "KeytoolsKey" },
      { " › ", "KeytoolsFaint" },
      { "g", "KeytoolsKey" },
      { "   ", "KeytoolsFaint" },
      { "git", "KeytoolsGroup" },
    }, shown.rows[1])
  end)
end)

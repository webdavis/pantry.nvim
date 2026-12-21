local t = require("test.testutil")

local example_value = require("pantry.helptools.core.example_value")

t.describe("helptools example value", function()
  t.it("gives the table an options example writes", function()
    t.eq(
      { columns = { "icon" }, float = { padding = 4 } },
      example_value('{ columns = { "icon" }, float = { padding = 4 } }')
    )
  end)
end)

local t = require("test.testutil")

local example_diff = require("pantry.helptools.core.example_diff")

local SETTINGS = {
  { path = "columns", default = { "icon" }, type = "list" },
  { path = "float.padding", default = 2, type = "number" },
  { path = "float.border", default = false, type = "boolean" },
  { path = "watch_for_changes", default = false, type = "boolean", yours = true },
}

t.describe("helptools example diff", function()
  t.it("gives each setting the example changes from its default", function()
    t.eq(
      { { path = "float.padding", example = 4, default = 2 } },
      example_diff({ columns = { "icon" }, float = { padding = 4 } }, SETTINGS)
    )
  end)

  t.it("gives a setting the example leaves at its default but the user changed", function()
    t.eq(
      { { path = "watch_for_changes", example = false, default = false, yours = true } },
      example_diff({ watch_for_changes = false, float = { border = false } }, SETTINGS)
    )
  end)
end)

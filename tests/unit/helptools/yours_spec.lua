local t = require("test.testutil")

local yours = require("pantry.helptools.core.yours")

local ROWS = {
  { path = "columns", default = { "icon" }, type = "list" },
  { path = "float.padding", default = 2, type = "number" },
}

t.describe("helptools yours", function()
  t.it("gives a setting the user's value where it differs from the default", function()
    t.eq({
      { path = "columns", default = { "icon" }, type = "list" },
      { path = "float.padding", default = 2, type = "number", yours = 4 },
    }, yours(ROWS, { columns = { "icon" }, float = { padding = 4 } }))
  end)
end)

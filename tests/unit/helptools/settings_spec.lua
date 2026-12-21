local t = require("test.testutil")

local settings = require("pantry.helptools.core.settings")

t.describe("helptools settings", function()
  t.it("writes each nested default as a dotted path with its value and type", function()
    local rows = settings({ view_options = { show_hidden = false, sort = { natural = "yes" } }, depth = 2 })

    t.eq({
      { path = "depth", default = 2, type = "number" },
      { path = "view_options.show_hidden", default = false, type = "boolean" },
      { path = "view_options.sort.natural", default = "yes", type = "string" },
    }, rows)
  end)
end)

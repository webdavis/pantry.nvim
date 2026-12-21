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

  t.it("keeps a list, an empty table included, as one value", function()
    local rows = settings({ columns = { "icon", "size" }, extra = {} })

    t.eq({
      { path = "columns", default = { "icon", "size" }, type = "list" },
      { path = "extra", default = {}, type = "list" },
    }, rows)
  end)

  t.it("shows a function default as the word function", function()
    local rows = settings({ on_attach = function() end })

    t.eq({ { path = "on_attach", default = "function", type = "function" } }, rows)
  end)

  t.it("leaves out a private setting, one whose path has a part starting with _", function()
    local rows = settings({ _by_scheme = { files = "oil://" }, view = { _cache = 1, show = true } })

    t.eq({ { path = "view.show", default = true, type = "boolean" } }, rows)
  end)
end)

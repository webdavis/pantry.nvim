local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

local day = 86400
local now = 100 * day

t.describe("packtools unused report", function()
  t.it("lists the listed plugins with no load in the last days, never loaded ones too", function()
    local actions = make_sut({
      now = now,
      entries = { { name = "oil" }, { name = "flash" }, { name = "mini" }, { name = "neogit" } },
      last_loaded = { oil = now - 40 * day, flash = now - 2 * day },
      records = { { plugin = "neogit", at = 0, took = 1, why = "startup" } },
    })

    t.eq({
      { plugin = "oil", last_loaded = now - 40 * day },
      { plugin = "mini" },
    }, actions.unused(30))
  end)
end)

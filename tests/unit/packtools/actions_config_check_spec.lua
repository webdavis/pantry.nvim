local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

local hook = function() end

t.describe("packtools config check", function()
  t.it("names listed plugins with neither a setup hook nor a setup file", function()
    local actions = make_sut({
      entries = { { name = "oil", setup = hook }, { name = "flash" }, { name = "mini" } },
      setup_files = { "flash" },
    })

    t.eq({ { plugin = "mini", message = "has no setup hook or setup file" } }, actions.config_check())
  end)
end)

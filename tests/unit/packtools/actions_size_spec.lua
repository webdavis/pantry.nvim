local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools size report", function()
  t.it("gives each installed plugin's bytes on disk, largest first, and the total", function()
    local actions = make_sut({
      installed = { oil = { rev = "a" }, flash = { rev = "b" } },
      bytes = { ["/pack/oil"] = 100, ["/pack/flash"] = 300 },
    })

    t.eq(
      { { plugin = "flash", bytes = 300 }, { plugin = "oil", bytes = 100 }, { plugin = "total", bytes = 400 } },
      actions.size()
    )
  end)
end)

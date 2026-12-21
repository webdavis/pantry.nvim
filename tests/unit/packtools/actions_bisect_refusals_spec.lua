local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools bisect refusals", function()
  t.it("refuses to start a bisect when no update was recorded", function()
    local actions, pack = make_sut({})

    t.eq({
      { { plugin = "all plugins", message = "no update to bisect" } },
      {},
    }, { actions.bisect_start(), pack.reverts })
  end)
end)

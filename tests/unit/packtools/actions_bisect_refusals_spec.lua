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

  t.it("refuses to start a bisect while one is running", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "a2" } },
      updates = { oil = { from = "a1", to = "a2" } },
      last_update = { "oil" },
      bisect = { moved = { "oil" }, suspects = { "oil" } },
    })

    t.eq({
      { { plugin = "all plugins", message = "a bisect is running; finish it with bisect_reset" } },
      {},
    }, { actions.bisect_start(), pack.reverts })
  end)

  t.it("refuses good, bad and reset when no bisect is running", function()
    local actions, pack = make_sut({})
    local refused = { { plugin = "all plugins", message = "no bisect is running; start one with bisect_start" } }

    t.eq(
      { refused, refused, refused, {} },
      { actions.bisect_good(), actions.bisect_bad(), actions.bisect_reset(), pack.reverts }
    )
  end)
end)

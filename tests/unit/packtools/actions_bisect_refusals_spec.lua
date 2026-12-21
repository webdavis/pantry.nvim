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

  t.it("refuses every bisect step until Neovim restarts after a change", function()
    local unfinished = { unfinished = { plugin = "oil", doing = "updating" } }
    local fresh = make_sut({ session = vim.deepcopy(unfinished), last_update = { "oil" } })
    local ongoing, pack =
      make_sut({ session = vim.deepcopy(unfinished), bisect = { moved = { "oil" }, suspects = { "oil" } } })
    local refused = { { plugin = "oil", message = "restart Neovim to finish updating oil" } }

    t.eq(
      { refused, refused, refused, refused, {} },
      { fresh.bisect_start(), ongoing.bisect_good(), ongoing.bisect_bad(), ongoing.bisect_reset(), pack.reverts }
    )
  end)

  t.it("refuses update, undo, restore and clean while a bisect is running", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "a2" } },
      updates = { oil = { from = "a1", to = "a2" } },
      bisect = { moved = { "oil" }, suspects = { "oil" } },
    })
    local refused = { { plugin = "all plugins", message = "a bisect is running; finish it with bisect_reset" } }

    t.eq(
      { refused, refused, refused, refused, {}, {} },
      { actions.update(), actions.undo("oil"), actions.restore(), actions.clean(), pack.calls, pack.reverts }
    )
  end)
end)

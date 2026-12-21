local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools undo action", function()
  t.it("records each plugin's revision before and after an update", function()
    local actions, pack, state = make_sut({ installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" } } })
    pack.after = { oil = "ccc" }

    actions.update({ "oil", "flash" })

    t.eq({ oil = { from = "aaa", to = "ccc" } }, state.updates)
  end)

  t.it("returns a plugin to its revision before the last update and forgets that update", function()
    local actions, pack, state = make_sut({
      installed = { oil = { rev = "ccc" } },
      updates = { oil = { from = "aaa", to = "ccc" } },
    })

    local undone = actions.undo("oil")

    t.eq({ { "oil", "aaa" } }, pack.reverts)
    t.eq({ { plugin = "oil", from = "ccc", to = "aaa" } }, undone)
    t.eq({}, state.updates)
  end)
end)

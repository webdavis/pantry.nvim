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
    t.eq({ { plugin = "oil", from = "ccc", to = "aaa", restart = true } }, undone)
    t.eq({}, state.updates)
  end)

  t.it("gives a problem row and changes nothing when the plugin has no update to undo", function()
    local actions, pack = make_sut({ installed = { oil = { rev = "ccc" } } })

    t.eq({ { plugin = "oil", message = "has no update to undo" } }, actions.undo("oil"))
    t.eq({}, pack.reverts)
  end)

  local undone = function()
    local actions, pack =
      make_sut({ installed = { oil = { rev = "ccc" } }, updates = { oil = { from = "aaa", to = "ccc" } } })
    actions.undo("oil")
    pack.calls = {}
    return actions, pack
  end
  local blocked = { { plugin = "oil", message = "restart Neovim to finish undoing oil" } }

  t.it("refuses to update until Neovim restarts after an undo", function()
    local actions, pack = undone()

    t.eq(blocked, actions.update({ "oil" }))
    t.eq({}, pack.calls)
  end)

  t.it("refuses to restore until Neovim restarts after an undo", function()
    local actions, pack = undone()

    t.eq(blocked, actions.restore())
    t.eq({}, pack.calls)
  end)

  t.it("refuses to clean until Neovim restarts after an undo", function()
    local actions, pack = undone()

    t.eq(blocked, actions.clean())
    t.eq({}, pack.calls)
  end)

  t.it("refuses another undo until Neovim restarts after an undo", function()
    local actions, pack = undone()

    t.eq(blocked, actions.undo("oil"))
    t.eq({ { "oil", "aaa" } }, pack.reverts)
  end)
end)

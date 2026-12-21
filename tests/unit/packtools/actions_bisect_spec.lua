local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools bisect actions", function()
  t.it("remembers which plugins the last update moved together", function()
    local actions, pack, state =
      make_sut({ installed = { oil = { rev = "a1" }, flash = { rev = "b1" }, mini = { rev = "c1" } } })
    pack.after = { oil = "a2", mini = "c2" }

    actions.update()

    t.eq({ "mini", "oil" }, state.last_update)
  end)
end)

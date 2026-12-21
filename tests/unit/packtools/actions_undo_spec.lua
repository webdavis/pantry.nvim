local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools undo action", function()
  t.it("records each plugin's revision before and after an update", function()
    local actions, pack, state = make_sut({ installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" } } })
    pack.after = { oil = "ccc" }

    actions.update({ "oil", "flash" })

    t.eq({ oil = { from = "aaa", to = "ccc" } }, state.updates)
  end)
end)

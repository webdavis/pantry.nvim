local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools updates count action", function()
  t.it("gives the last known count without asking git, and zero before any check", function()
    local checked, pack = make_sut({ update_check = { checked = 5, count = 3 } })
    local never = make_sut({})

    t.eq({ 3, 0, nil }, { checked.updates_count(), never.updates_count(), pack.calls[1] })
  end)
end)

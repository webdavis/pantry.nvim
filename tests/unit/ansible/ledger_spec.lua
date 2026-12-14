local t = require("test.testutil")
local ledger = require("pantry.ansible.core.ledger")
local eq = t.eq

t.describe("ansible ledger", function()
  t.it("a new run takes the number after the highest one", function()
    local runs = { { id = 3 }, { id = 9 }, { id = 4 } }

    eq(10, ledger.next_id(runs))
    eq(1, ledger.next_id({}))
  end)

  t.it("the last run of a project is the newest one started in it", function()
    local runs = {
      { id = 1, root = "/lab" },
      { id = 2, root = "/lab" },
      { id = 3, root = "/other" },
    }

    local last = ledger.last(runs, "/lab")

    eq(2, last.id)
    eq(nil, ledger.last(runs, "/new"))
  end)
end)

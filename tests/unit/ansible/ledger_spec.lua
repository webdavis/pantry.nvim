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

  t.it("the current run is one waiting for input, before the selected one, before the earliest", function()
    local runs = {
      { id = 1, root = "/lab" },
      { id = 2, root = "/lab" },
      { id = 3, root = "/lab", waiting = true },
    }

    eq(3, ledger.current(runs, 2).id)
  end)

  t.it("without a run waiting, the selected run is current while it is going", function()
    local runs = { { id = 1 }, { id = 2 }, { id = 3, result = "done" } }

    eq({ 2, 1 }, { ledger.current(runs, 2).id, ledger.current(runs, 3).id })
  end)

  t.it("no run is current when every run has ended", function()
    local runs = { { id = 1, result = "failed" }, { id = 2, result = "done" } }

    eq(nil, ledger.current(runs, 2))
  end)

  t.it("the list shows the newest run first", function()
    local runs = { { id = 2 }, { id = 5 }, { id = 3 } }

    local ordered = vim.tbl_map(function(run)
      return run.id
    end, ledger.order(runs))

    eq({ 5, 3, 2 }, ordered)
  end)

  t.it("output is dropped for finished runs past the newest few, but never for a running or shown run", function()
    local runs = {
      { id = 1, result = "done" },
      { id = 2 },
      { id = 3, result = "failed" },
      { id = 4, result = "done" },
      { id = 5, result = "done" },
    }

    local dropped = vim.tbl_map(function(run)
      return run.id
    end, ledger.past(runs, 2, 3))

    eq({ 1 }, dropped)
  end)
end)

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

  t.it("a run is saved as its metadata only", function()
    local run = {
      id = 7,
      root = "/lab",
      kind = "role",
      path = "/lab/roles/web",
      name = "web",
      hosts = "admin",
      mode = "check",
      started = 1000,
      duration = 278,
      result = "failed",
      exit = 2,
      term = { buf = 4, job = 9, pid = 300 },
      state = { tasks = { a = { hosts = { bob = { msg = "secret value" } } } } },
      playbook = "/tmp/role.yml",
    }

    local record = ledger.record(run)

    eq({
      id = 7,
      root = "/lab",
      kind = "role",
      path = "/lab/roles/web",
      name = "web",
      hosts = "admin",
      mode = "check",
      started = 1000,
      duration = 278,
      result = "failed",
      exit = 2,
    }, record)
  end)

  t.it("a saved run that never ended is lost after a restart", function()
    local run = { root = "/lab", kind = "playbook", path = "/lab/site.yml", name = "site.yml", mode = "run" }
    local records =
      { vim.tbl_extend("force", run, { id = 1, result = "done" }), vim.tbl_extend("force", run, { id = 2 }) }

    local restored = ledger.restore(records)

    eq({ "done", "lost" }, { restored[1].result, restored[2].result })
  end)

  t.it("a saved run without its number, name or paths is dropped", function()
    local good = { id = 1, root = "/lab", kind = "playbook", path = "/lab/site.yml", name = "site.yml", mode = "run" }
    local records = { good, { id = "2", root = "/lab" }, "junk", vim.tbl_extend("force", good, { id = 3, kind = "x" }) }

    local restored = ledger.restore(records)

    eq(
      { 1 },
      vim.tbl_map(function(run)
        return run.id
      end, restored)
    )
  end)

  t.it("saving merges the runs another Neovim saved, keeps ours on a clash and drops the oldest finished", function()
    local run = function(id, started, result)
      return { id = id, root = "/lab", started = started, result = result, name = "site.yml" }
    end
    local disk = { run(1, 100, "done"), run(2, 200, "failed"), run(3, 300) }
    local ours = { run(3, 300, "done"), run(1, 400, "done") }

    local merged = ledger.merge(disk, ours, 2)

    eq(
      { { 1, 400 }, { 3, 300 } },
      vim.tbl_map(function(each)
        return { each.id, each.started }
      end, merged)
    )
  end)
end)

local t = require("test.testutil")

local make_sut = function()
  local seen = { added = {}, problems = {} }
  local now = 10
  local ports = {
    packadd = function(entry)
      seen.added[#seen.added + 1] = entry.name
      if entry.name == "missing" then
        error("not installed", 0)
      end
      now = now + 2
    end,
    clock = function()
      return now
    end,
    notice = function(problem)
      seen.problems[#seen.problems + 1] = problem
    end,
    records = require("pantry.packtools.core.records").new(),
  }
  return require("pantry.packtools.core.loader").new(ports), seen, ports.records
end

t.describe("packtools loader", function()
  t.it("loads a plugin's files and its setup, and keeps when, how long and why", function()
    local loader, seen, records = make_sut()
    local ran = 0

    loader.load({
      name = "oil",
      setup = function()
        ran = ran + 1
      end,
    }, "late")

    t.eq({ "oil" }, seen.added)
    t.eq(1, ran)
    t.eq({ { plugin = "oil", at = 10, took = 2, why = "late" } }, records.slowest())
  end)

  t.it("loads a plugin only once", function()
    local loader, seen = make_sut()
    local entry = { name = "oil" }

    loader.load(entry, "late")
    loader.load(entry, "wake")

    t.eq({ "oil" }, seen.added)
  end)

  t.it("reports a setup that fails and loads the next plugin", function()
    local loader, seen, records = make_sut()

    loader.load({
      name = "broken",
      setup = function()
        error("boom", 0)
      end,
    }, "late")
    loader.load({ name = "oil" }, "late")

    t.eq({ { plugin = "broken", field = "setup", message = "boom" } }, seen.problems)
    t.eq({ "broken", "oil" }, seen.added)
    t.eq(2, #records.slowest())
  end)

  t.it("reports files that fail to load and skips the plugin's setup", function()
    local loader, seen = make_sut()
    local ran = false

    loader.load({
      name = "missing",
      setup = function()
        ran = true
      end,
    }, "late")

    t.eq({ { plugin = "missing", field = "files", message = "not installed" } }, seen.problems)
    t.eq(false, ran)
  end)

  t.it("tries a plugin again after its files failed to load, and keeps no record of the failure", function()
    local loader, seen, records = make_sut()

    loader.load({ name = "missing" }, "late")
    loader.load({ name = "missing" }, "wake")

    t.eq({ { "missing", "missing" }, {} }, { seen.added, records.slowest() })
  end)
end)

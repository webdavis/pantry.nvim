local t = require("test.testutil")

local make_sut = function()
  local seen = { steps = {}, armed = {} }
  local step = function(name)
    return function(value)
      seen.steps[#seen.steps + 1] = { name, value }
    end
  end
  local ports = {
    notice = { problems = step("problems"), problem = step("problem") },
    pack = {
      add = function(entries)
        step("add")(vim.tbl_map(function(entry)
          return entry.name
        end, entries))
      end,
    },
    packadd = function(entry)
      step("packadd")(entry.name)
    end,
    detect = function() end,
    autocmds = {
      groups = function()
        return {}
      end,
      buffers = function()
        return {}
      end,
      replay = function() end,
      settle = function() end,
    },
    clock = function()
      return 0
    end,
    searcher = {
      add = function(find)
        seen.find = find
        step("searcher.add")()
      end,
      remove = step("searcher.remove"),
    },
    events = {
      once = function(when, run)
        seen.armed[#seen.armed + 1] = run
        step("events.once")(when.pattern)
      end,
      clear = step("events.clear"),
    },
    moment = {
      arm = function(run)
        seen.moment = run
        step("moment.arm")()
      end,
      stop = step("moment.stop"),
    },
    listing = function(entries)
      return vim.tbl_map(function(entry)
        return { plugin = entry.name, modules = { entry.name } }
      end, entries)
    end,
  }
  return require("pantry.packtools.core.loading").new(ports), seen
end

local loaded = function(seen)
  local names = {}
  for _, step in ipairs(seen.steps) do
    if step[1] == "packadd" then
      names[#names + 1] = step[2]
    end
  end
  return names
end

local startup = { src = "a/early", when = "startup" }
local late = { src = "a/later" }
local event = { src = "a/evented", when = { event = "User", pattern = "Go" } }

t.describe("packtools loading", function()
  t.it("stops, reports, adds to the pack, loads startup entries, then arms wake-up, events and the moment", function()
    local loading, seen = make_sut()

    loading.start({ startup, late, event })

    t.eq({
      { "searcher.remove" },
      { "events.clear" },
      { "moment.stop" },
      { "problems", {} },
      { "add", { "early", "later", "evented" } },
      { "packadd", "early" },
      { "searcher.add" },
      { "events.once", "Go" },
      { "moment.arm" },
    }, seen.steps)
  end)

  t.it("loads a late entry only when the moment comes", function()
    local loading, seen = make_sut()
    loading.start({ late })

    seen.moment()

    t.eq({ "later" }, loaded(seen))
  end)

  t.it("loads an event entry only when its event fires", function()
    local loading, seen = make_sut()
    loading.start({ event })

    seen.armed[1]()

    t.eq({ "evented" }, loaded(seen))
  end)

  t.it("wakes an entry whose module is required", function()
    local loading, seen = make_sut()
    loading.start({ event })

    local woke = seen.find("evented.util")

    t.eq({ true, { "evented" } }, { woke, loaded(seen) })
  end)

  t.it("stops the first start before a second start begins", function()
    local loading, seen = make_sut()
    loading.start({ late })
    seen.steps = {}

    loading.start({ late })

    t.eq({ { "searcher.remove" }, { "events.clear" }, { "moment.stop" } }, vim.list_slice(seen.steps, 1, 3))
  end)

  t.it("loads an entry once across two starts", function()
    local loading, seen = make_sut()

    loading.start({ startup })
    loading.start({ startup })

    t.eq({ "early" }, loaded(seen))
  end)

  t.it("removes the wake-up step, the triggers and the moment on stop", function()
    local loading, seen = make_sut()
    loading.start({ late })
    seen.steps = {}

    loading.stop()

    t.eq({ { "searcher.remove" }, { "events.clear" }, { "moment.stop" } }, seen.steps)
  end)

  t.it("keeps the entries, the problems and the load records of the last start", function()
    local loading = make_sut()
    loading.start({ { src = "a/old", when = "startup" } })

    loading.start({ startup, { src = "a/bad", wake = "no" } })

    t.eq({
      { "early", "bad" },
      { { plugin = "bad", field = "wake", message = "must be true or false" } },
      { "old", "early" },
    }, {
      vim.tbl_map(function(entry)
        return entry.name
      end, loading.entries()),
      loading.problems(),
      vim.tbl_map(function(record)
        return record.plugin
      end, loading.records.slowest()),
    })
  end)
end)

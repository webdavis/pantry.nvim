local t = require("test.testutil")

local make_sut = function()
  local seen = { loads = {}, armed = {} }
  local ports = {
    loader = {
      load = function(entry, why)
        seen.loads[#seen.loads + 1] = { entry.name, why }
      end,
    },
    events = {
      once = function(when, run)
        seen.armed[#seen.armed + 1] = { when = when, run = run }
      end,
    },
    moment = function(run)
      seen.run = run
    end,
  }
  return require("pantry.packtools.core.schedule").new(ports), seen
end

t.describe("packtools schedule", function()
  t.it("loads no late plugin when it arms", function()
    local schedule, seen = make_sut()

    schedule.arm({ late = { { name = "a" }, { name = "b" } }, events = {} })

    t.eq({}, seen.loads)
  end)

  t.it("loads the late plugins in list order when the host says it is time", function()
    local schedule, seen = make_sut()
    schedule.arm({ late = { { name = "a" }, { name = "b" } }, events = {} })

    seen.run(function(next)
      next()
    end)

    t.eq({ { "a", "late" }, { "b", "late" } }, seen.loads)
  end)

  t.it("waits for a plugin's event and loads nothing when it arms", function()
    local schedule, seen = make_sut()
    local when = { event = "BufReadPre", pattern = "*.md" }

    schedule.arm({ late = {}, events = { { name = "obsidian", when = when } } })

    t.eq({ when, {} }, { seen.armed[1].when, seen.loads })
  end)

  t.it("loads a plugin the first time its event fires", function()
    local schedule, seen = make_sut()
    schedule.arm({ late = {}, events = { { name = "obsidian", when = { event = "BufReadPre" } } } })

    seen.armed[1].run()

    t.eq({ { "obsidian", "event" } }, seen.loads)
  end)
end)

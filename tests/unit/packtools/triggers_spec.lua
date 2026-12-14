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
  }
  return require("pantry.packtools.core.triggers").new(ports), seen
end

t.describe("packtools triggers", function()
  t.it("loads a plugin the first time its event fires", function()
    local triggers, seen = make_sut()
    local when = { event = "BufReadPre", pattern = "*.md" }

    triggers.arm({ { name = "obsidian", when = when } })
    t.eq({}, seen.loads)
    seen.armed[1].run()

    t.eq(when, seen.armed[1].when)
    t.eq({ { "obsidian", "event" } }, seen.loads)
  end)
end)

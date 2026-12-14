local t = require("test.testutil")

local make_sut = function(entries, loaded)
  local seen = { loads = {} }
  local ports = {
    loader = {
      load = function(entry, why)
        seen.loads[#seen.loads + 1] = { entry.name, why }
      end,
      loaded = function(entry)
        return loaded == entry.name
      end,
    },
    exists = function(entry, path)
      return path == "lua/" .. entry.name .. "/"
    end,
  }
  return require("pantry.packtools.core.wakeup").new(ports, entries), seen
end

t.describe("packtools wakeup", function()
  t.it("loads the plugin that holds a module require cannot find", function()
    local wakeup, seen = make_sut({ { name = "oil" } })

    local woke = wakeup.find("oil.actions")

    t.eq(true, woke)
    t.eq({ { "oil", "wake" } }, seen.loads)
  end)

  t.it("loads nothing for a module no listed plugin holds", function()
    local wakeup, seen = make_sut({ { name = "oil" } })

    local woke = wakeup.find("telescope")

    t.eq(false, woke)
    t.eq({}, seen.loads)
  end)

  t.it("wakes no plugin whose wake is false", function()
    local wakeup, seen = make_sut({ { name = "obsidian", wake = false } })

    local woke = wakeup.find("obsidian")

    t.eq(false, woke)
    t.eq({}, seen.loads)
  end)

  t.it("wakes no plugin that is already loaded", function()
    local wakeup, seen = make_sut({ { name = "oil" } }, "oil")

    local woke = wakeup.find("oil.missing")

    t.eq(false, woke)
    t.eq({}, seen.loads)
  end)
end)

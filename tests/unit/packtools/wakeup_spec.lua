local t = require("test.testutil")

local make_sut = function(entries)
  local seen = { loads = {}, listings = 0 }
  local ports = {
    loader = {
      load = function(entry, why)
        seen.loads[#seen.loads + 1] = { entry.name, why }
      end,
    },
    listing = function()
      seen.listings = seen.listings + 1
      return {
        { plugin = "oil", modules = { "oil" } },
        { plugin = "obsidian", modules = { "obsidian" } },
      }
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

  t.it("lists the plugins' modules only at the first miss", function()
    local wakeup, seen = make_sut({ { name = "oil" } })
    t.eq(0, seen.listings)

    wakeup.find("oil")
    wakeup.find("telescope")

    t.eq(1, seen.listings)
  end)
end)

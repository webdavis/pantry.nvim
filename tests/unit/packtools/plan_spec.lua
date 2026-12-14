local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.plan")
end

local names = function(entries)
  return vim.tbl_map(function(entry)
    return entry.name
  end, entries)
end

t.describe("packtools plan", function()
  t.it("splits the entries into startup, late and event loads, each in list order", function()
    local plan = make_sut()
    local swift = { event = "FileType", pattern = "swift" }

    local split = plan.split({
      { name = "a", when = "late" },
      { name = "b", when = "startup" },
      { name = "c", when = swift },
      { name = "d", when = "late" },
      { name = "e", when = "startup" },
      { name = "f", when = swift },
    })

    t.eq(
      { startup = { "b", "e" }, late = { "a", "d" }, events = { "c", "f" } },
      { startup = names(split.startup), late = names(split.late), events = names(split.events) }
    )
  end)
end)

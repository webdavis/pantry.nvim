local t = require("test.testutil")

local view = require("pantry.packtools.core.health_view")

local titles = function(rows)
  local out = {}
  for _, row in ipairs(rows) do
    if row.section then
      out[#out + 1] = row.section
    end
  end
  return out
end

t.describe("packtools health view", function()
  t.it("puts problems before notes and names the plugin on its row", function()
    local rows = view.rows({
      { plugin = "oil", field = "hold", message = "is held at v1: waits for a fix", info = true },
      { plugin = "gone", field = "install", message = "is not installed" },
    })

    t.eq({ "problems", "notes" }, titles(rows))
    t.eq("gone", rows[2].name)
  end)

  t.it("says all is well when no check found anything", function()
    t.eq({ "fine" }, titles(view.rows({})))
  end)

  t.it("counts the problems and notes in the header", function()
    t.eq("1 problem  ·  2 notes", view.header({ {}, { info = true }, { info = true } }))
  end)
end)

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
  t.it("puts errors before notes and names the plugin on its row", function()
    local rows = view.rows({
      { plugin = "oil", field = "hold", message = "is held at v1: waits for a fix", info = true },
      { plugin = "gone", field = "install", message = "is not installed" },
    })

    t.eq({ "errors", "notes" }, titles(rows))
    t.eq("gone", rows[2].name)
  end)

  t.it("says all is well when no check found anything", function()
    t.eq({ "fine" }, titles(view.rows({})))
  end)

  t.it("names the Neovim version and counts the errors, warnings and notes in the header", function()
    t.eq(
      "Neovim 0.12.1  ·  1 error  ·  1 warning  ·  2 notes",
      view.header({ {}, { field = "lock" }, { info = true }, { info = true } }, "0.12.1")
    )
  end)

  t.it("puts a drifted lock, another source or an unlisted plugin under warnings", function()
    local rows =
      view.rows({ { plugin = "a", field = "lock" }, { plugin = "b", field = "src" }, { plugin = "c", field = "list" } })

    t.eq({ { "warnings" }, "warn" }, { titles(rows), rows[2].icon[1] })
  end)
end)

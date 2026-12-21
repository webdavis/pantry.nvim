local t = require("test.testutil")

local view = require("pantry.packtools.core.update_view")

local titles = function(rows)
  local out = {}
  for _, row in ipairs(rows) do
    if row.section then
      out[#out + 1] = row.section
    end
  end
  return out
end

local pending = {
  { plugin = "blink", commits = 3, breaking = true, breaking_commits = { { rev = "c1", subject = "feat!: drop v1" } } },
  { plugin = "oil", commits = 1 },
  { plugin = "xcode", commits = 2 },
  { plugin = "flash", commits = 4 },
}
local list = { { name = "xcode", hold = "until Xcode 27" }, { name = "oil" } }

t.describe("packtools update view", function()
  t.it("says it is fetching while the pending updates are not known yet", function()
    t.eq({ { section = "fetching", alpha = 0.35 } }, view.rows(nil, list, {}))
    t.eq("fetching the new commits…", view.header(nil, list, {}))
  end)

  t.it("puts breaking updates first, then updates, then held and skipped plugins", function()
    local rows = view.rows(pending, list, { flash = true })

    t.eq({ "breaking", "updates", "held", "skipped" }, titles(rows))
  end)

  t.it("marks a held plugin's row so it is never updated", function()
    local rows = view.rows(pending, list, {})
    local held = vim.tbl_filter(function(row)
      return row.name == "xcode"
    end, rows)

    t.eq("until Xcode 27", held[1].held)
  end)

  t.it("applies every update except the held and the skipped ones", function()
    t.eq({ "blink", "oil" }, view.apply_all(pending, list, { flash = true }))
  end)

  t.it("counts the updates, the breaking ones, the held and the skipped in the header", function()
    t.eq("2 updates, 1 breaking  ·  1 held  ·  1 skipped", view.header(pending, list, { flash = true }))
  end)
end)

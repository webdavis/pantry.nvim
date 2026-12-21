local t = require("test.testutil")
local updates_count = require("pantry.packtools.core.updates_count")

local day = 86400

t.describe("packtools updates count", function()
  t.it("counts the plugins pending says have new commits", function()
    local rows = {
      { plugin = "oil", commits = 2 },
      { plugin = "flash", commits = 1, breaking = true },
      { plugin = "mini", message = "version ranges and tags show no new commits", info = true },
    }

    t.eq(2, updates_count.count(rows))
  end)

  t.it("checks again only once a day has passed since the last check", function()
    t.eq(
      { false, true },
      { updates_count.due(10 * day, 11 * day - 1, "daily"), updates_count.due(10 * day, 11 * day, "daily") }
    )
  end)

  t.it("checks when it never checked before", function()
    t.eq(true, updates_count.due(nil, day, "daily"))
  end)

  t.it("never checks when checking for updates is off", function()
    t.eq(false, updates_count.due(nil, day, false))
  end)
end)

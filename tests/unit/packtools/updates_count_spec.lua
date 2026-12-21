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
end)

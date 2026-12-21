local t = require("test.testutil")
local wait = require("pantry.packtools.core.wait")

local day = 86400
local now = 100 * day

t.describe("packtools wait days", function()
  t.it("takes the newest new commit that is at least the given days old", function()
    local commits =
      { { rev = "c3", date = now - day }, { rev = "c2", date = now - 4 * day }, { rev = "c1", date = now - 9 * day } }

    t.eq({ rev = "c2" }, wait.pick(commits, now, 3))
  end)
end)

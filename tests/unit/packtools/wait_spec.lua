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

  t.it("says how many new commits wait and in how many days the first one qualifies", function()
    local commits =
      { { rev = "c3", date = now - day }, { rev = "c2", date = now - day - 1 }, { rev = "c1", date = now - day - 2 } }

    t.eq({ message = "3 new commits, the first qualifies in 2 days" }, wait.pick(commits, now, 3))
  end)

  t.it("has nothing to do for a plugin with no new commits", function()
    t.eq(nil, wait.pick({}, now, 3))
  end)

  t.it("writes one new commit and one day in the singular", function()
    t.eq(
      { message = "1 new commit, the first qualifies in 1 day" },
      wait.pick({ { rev = "c1", date = now - 2 * day } }, now, 3)
    )
  end)
end)

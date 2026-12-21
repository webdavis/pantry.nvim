local t = require("test.testutil")
local breaking = require("pantry.packtools.core.breaking")

t.describe("packtools breaking updates", function()
  t.it("flags a commit whose conventional type has a bang before the colon", function()
    local commits = {
      { rev = "c2", subject = "fix: small", body = "" },
      { rev = "c1", subject = "feat!: drop setup()", body = "" },
    }

    t.eq(
      { breaking = true, breaking_commits = { { rev = "c1", subject = "feat!: drop setup()" } } },
      breaking.of(commits)
    )
  end)

  t.it("flags a scoped type with a bang before the colon", function()
    t.eq(true, breaking.of({ { rev = "c1", subject = "refactor(api)!: rename", body = "" } }).breaking)
  end)
end)

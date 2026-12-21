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

  t.it("flags a commit whose body has a BREAKING CHANGE footer", function()
    local commit = { rev = "c1", subject = "feat: new api", body = "Longer text.\n\nBREAKING CHANGE: setup() is gone" }

    t.eq(true, breaking.of({ commit }).breaking)
  end)

  t.it("flags a commit whose body has a BREAKING-CHANGE footer", function()
    t.eq(true, breaking.of({ { rev = "c1", subject = "feat: x", body = "BREAKING-CHANGE: gone" } }).breaking)
  end)

  t.it("leaves an update with no breaking commit unflagged", function()
    t.eq({}, breaking.of({ { rev = "c1", subject = "feat: mention BREAKING CHANGE: in docs", body = "" } }))
  end)
end)

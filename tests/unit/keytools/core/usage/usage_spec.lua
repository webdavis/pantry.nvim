local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.usage.usage")
end

t.describe("keytools usage", function()
  t.it("counts the uses of a key in the last days only, today included", function()
    local usage = make_sut()
    local days = { ["2026-12-14"] = 2, ["2026-11-15"] = 3, ["2026-11-14"] = 7 }

    local uses = usage.uses(days, "2026-12-14", 30)

    t.eq(5, uses)
  end)

  t.it(
    "puts a key never used in the last days in never, one used fewer than rarely times in rarely, else most",
    function()
      local usage = make_sut()
      local options = { days = 30, rarely = 5 }

      local groups = vim.tbl_map(function(days)
        return usage.of(days, "2026-12-14", options)
      end, { { ["2026-01-01"] = 9 }, { ["2026-12-14"] = 4 }, { ["2026-12-13"] = 5 } })

      t.eq({
        { group = "never", uses = 0 },
        { group = "rarely", uses = 4 },
        { group = "most", uses = 5 },
      }, groups)
    end
  )

  t.it("adds one use for a key on a day", function()
    local usage = make_sut()
    local counts = { ["n gx"] = { ["2026-12-14"] = 1 } }

    usage.add(counts, "n gx", "2026-12-14")
    usage.add(counts, "n gx", "2026-12-15")
    usage.add(counts, "x gc", "2026-12-15")

    t.eq({ ["n gx"] = { ["2026-12-14"] = 2, ["2026-12-15"] = 1 }, ["x gc"] = { ["2026-12-15"] = 1 } }, counts)
  end)

  t.it("drops the days older than the last days, and a key left with none", function()
    local usage = make_sut()
    local counts = { ["n gx"] = { ["2026-12-14"] = 2, ["2026-11-14"] = 1 }, ["n gc"] = { ["2026-11-01"] = 3 } }

    local kept = usage.trimmed(counts, "2026-12-14", 30)

    t.eq({ ["n gx"] = { ["2026-12-14"] = 2 } }, kept)
  end)

  t.it("merges two sets of counts by adding them, leaving both as they were", function()
    local usage = make_sut()
    local one = { ["n gx"] = { ["2026-12-14"] = 2 } }
    local two = { ["n gx"] = { ["2026-12-14"] = 1, ["2026-12-13"] = 1 }, ["n gc"] = { ["2026-12-14"] = 4 } }

    local merged = usage.merged(one, two)

    t.eq({
      { ["n gx"] = { ["2026-12-14"] = 3, ["2026-12-13"] = 1 }, ["n gc"] = { ["2026-12-14"] = 4 } },
      { ["2026-12-14"] = 2 },
    }, { merged, one["n gx"] })
  end)
end)

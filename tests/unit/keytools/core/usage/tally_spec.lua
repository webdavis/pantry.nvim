local t = require("test.testutil")

local make_sut = function(results, on_file)
  local writes = {}
  local tally = require("pantry.keytools.core.usage.tally").new({
    today = function()
      return "2026-12-14"
    end,
    read = function()
      return on_file or {}
    end,
    write = function(_, counts)
      writes[#writes + 1] = vim.deepcopy(counts)
      return table.remove(results, 1)
    end,
  }, { file = "/state/usage.json", days = 30 })
  return tally, writes
end

t.describe("keytools tally", function()
  t.it("keeps the new uses when a write fails, and writes them with the next save", function()
    local tally, writes = make_sut({ false, true, true })
    tally.add({ mode = "n", keys = { "g", "x" } })

    tally.save()
    tally.add({ mode = "n", keys = { "g", "x" } })
    tally.save()
    tally.save()

    t.eq({ { ["n gx"] = { ["2026-12-14"] = 1 } }, { ["n gx"] = { ["2026-12-14"] = 2 } } }, writes)
  end)

  t.it("adds the new uses to what another session wrote since", function()
    local tally, writes = make_sut({ true }, { ["n gx"] = { ["2026-12-14"] = 2 } })
    tally.add({ mode = "n", keys = { "g", "x" } })
    tally.add({ mode = "n", keys = { "g", "c" } })

    tally.save()

    t.eq({ { ["n gx"] = { ["2026-12-14"] = 3 }, ["n gc"] = { ["2026-12-14"] = 1 } } }, writes)
  end)

  t.it("drops the uses older than the last days when it saves", function()
    local tally, writes = make_sut({ true }, { ["n gx"] = { ["2026-10-01"] = 2 } })
    tally.add({ mode = "n", keys = { "g", "c" } })

    tally.save()

    t.eq({ { ["n gc"] = { ["2026-12-14"] = 1 } } }, writes)
  end)
end)

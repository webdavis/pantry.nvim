local t = require("test.testutil")

local make_sut = function(results)
  local writes = {}
  local tally = require("pantry.keytools.core.usage.tally").new({
    today = function()
      return "2026-12-14"
    end,
    read = function()
      return {}
    end,
    write = function(fresh)
      writes[#writes + 1] = vim.deepcopy(fresh)
      return table.remove(results, 1)
    end,
  })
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
end)

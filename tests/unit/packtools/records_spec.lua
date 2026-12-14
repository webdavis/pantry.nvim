local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.records").new()
end

local plugins = function(records)
  return vim.tbl_map(function(record)
    return record.plugin
  end, records)
end

t.describe("packtools records", function()
  t.it("gives each plugin's load, slowest first", function()
    local records = make_sut()
    local quick = { plugin = "quick", at = 10, took = 0.5, why = "startup" }
    local slow = { plugin = "slow", at = 12, took = 9.1, why = "late" }

    records.add(quick)
    records.add(slow)

    t.eq({ slow, quick }, records.slowest())
  end)

  t.it("gives loads that took the same time in the order they were kept", function()
    local records = make_sut()
    local order = {}
    for at = 1, 12 do
      order[at] = "plugin" .. at
      records.add({ plugin = order[at], at = at, took = 1, why = "late" })
    end

    local slowest = records.slowest()

    t.eq(order, plugins(slowest))
  end)
end)

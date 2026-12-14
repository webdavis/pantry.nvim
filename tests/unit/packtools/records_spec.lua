local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.records").new()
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
end)

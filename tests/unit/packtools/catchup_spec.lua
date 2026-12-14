local t = require("test.testutil")

local make_sut = function(groups, buffers)
  local seen = { replayed = {}, group_reads = 0 }
  local ports = {
    groups = function()
      seen.group_reads = seen.group_reads + 1
      return vim.deepcopy(groups)
    end,
    buffers = function()
      return buffers
    end,
    replay = function(group, buffer)
      seen.replayed[#seen.replayed + 1] = { group, buffer }
    end,
    settle = function() end,
  }
  return require("pantry.packtools.core.catchup").new(ports), seen
end

t.describe("packtools catchup", function()
  t.it("runs the groups a load created again for each open file", function()
    local groups = { "Old" }
    local catchup, seen = make_sut(groups, { 3, 7 })

    catchup.around({ name = "oil" }, function()
      groups[2] = "OilNew"
    end)

    t.eq({ { "OilNew", 3 }, { "OilNew", 7 } }, seen.replayed)
  end)

  t.it("reads no autocommands when no file is open", function()
    local catchup, seen = make_sut({ "Old" }, {})

    catchup.around({ name = "oil" }, function() end)

    t.eq(0, seen.group_reads)
  end)
end)

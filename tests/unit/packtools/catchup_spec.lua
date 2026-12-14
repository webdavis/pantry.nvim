local t = require("test.testutil")

local make_sut = function(groups, buffers)
  local seen = { replayed = {} }
  local ports = {
    groups = function()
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
end)

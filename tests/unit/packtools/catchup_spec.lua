local t = require("test.testutil")

local make_sut = function(groups, buffers)
  local seen = { replayed = {}, settled = {}, group_reads = 0 }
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
    settle = function(entry, buffer)
      seen.settled[#seen.settled + 1] = { entry.name, buffer }
    end,
    settle_after = function(entry, buffer)
      seen.watched = { entry.name, buffer, loaded = seen.loaded }
      return function()
        seen.finished = { entry.name, buffer, loaded = seen.loaded }
      end
    end,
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

  t.it("leaves the file a read trigger is reading to its own autocommands, but not a file type trigger's", function()
    local replayed = {}
    for _, event in ipairs({ "BufReadPre", "FileType" }) do
      local groups = { "Old" }
      local catchup, seen = make_sut(groups, { 3, 7 })
      catchup.around({ name = "oil" }, function()
        groups[2] = "OilNew"
      end, { event = event, buf = 3 })
      replayed[event] = seen.replayed
    end

    t.eq({ BufReadPre = { { "OilNew", 7 } }, FileType = { { "OilNew", 3 }, { "OilNew", 7 } } }, replayed)
  end)

  t.it("settles the plugin's file type files in each open file but the trigger's", function()
    local catchup, seen = make_sut({}, { 3, 7 })

    catchup.around({ name = "oil" }, function() end, { event = "FileType", buf = 3 })

    t.eq({ { "oil", 7 } }, seen.settled)
  end)

  t.it("reads no autocommands when no file is open", function()
    local catchup, seen = make_sut({ "Old" }, {})

    catchup.around({ name = "oil" }, function() end)

    t.eq(0, seen.group_reads)
  end)

  t.it("watches the buffer a trigger fired in from before the load and settles it once the load is done", function()
    local catchup, seen = make_sut({ "Old" }, {})

    catchup.around({ name = "rustaceanvim" }, function()
      seen.loaded = true
    end, { event = "FileType", buf = 4 })

    t.eq({ { "rustaceanvim", 4 }, { "rustaceanvim", 4, loaded = true } }, { seen.watched, seen.finished })
  end)
end)

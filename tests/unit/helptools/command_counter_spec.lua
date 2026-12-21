local t = require("test.testutil")

local counter = require("pantry.helptools.core.command_counter")

local memory = function()
  local port = { writes = 0 }
  port.read = function()
    return port.saved and vim.deepcopy(port.saved)
  end
  port.write = function(state)
    port.saved, port.writes = vim.deepcopy(state), port.writes + 1
  end
  return port
end

t.describe("helptools command counter", function()
  t.it("counts each run of a command typed on the command line", function()
    local counts = counter(memory())

    counts.ran("'<,'>Oil! --float")
    counts.ran("Oil")

    t.eq({ Oil = 2 }, counts.counts())
  end)

  t.it("writes the counts only when asked to save them", function()
    local port = memory()
    local counts = counter(port)

    counts.ran("Oil")
    counts.ran("Oil")
    local before = port.writes
    counts.save()

    t.eq({ 0, 1, { Oil = 2 } }, { before, port.writes, port.saved })
  end)
end)

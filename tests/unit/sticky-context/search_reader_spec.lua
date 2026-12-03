local t = require("test.testutil")
local SearchMatches = require("pantry.sticky-context.read.search_matches")

local make_sut = function(elapsed)
  local now = 0
  return SearchMatches.new({
    pattern = function()
      return "Needle"
    end,
    win_call = function(_, read)
      return read()
    end,
    line = function()
      return 4
    end,
    search = function(_, _, _, _, skip)
      skip()
      now = elapsed
      return 0
    end,
    now = function()
      return now
    end,
  })
end

t.describe("sticky-context search reader", function()
  t.it("discards matches already found when the scan runs out of time", function()
    local read = make_sut(11 * 1e6)

    local found = read(1, { line = 3, last = 5 })

    t.eq(nil, found)
  end)
end)

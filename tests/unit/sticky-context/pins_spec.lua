local t = require("test.testutil")
local pins = require("pantry.sticky-context.core.pins")

local scope = function(line, kind)
  return { line = line, kind = kind or "condition" }
end

local lines_of = function(chosen)
  return vim.tbl_map(function(pinned)
    return pinned.line
  end, chosen.pinned)
end

t.describe("sticky-context pins", function()
  t.it("pins every scope when they all fit", function()
    local chain = { scope(1, "function"), scope(4), scope(9) }

    local chosen = pins.choose(chain, { height = 4, room = 10 })

    t.eq({ 1, 4, 9 }, lines_of(chosen))
  end)
end)

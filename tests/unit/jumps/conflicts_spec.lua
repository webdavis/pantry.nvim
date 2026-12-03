local t = require("test.testutil")
local conflicts = require("pantry.jumps.core.conflicts")

local make_sut = function()
  return { "intro", "<<<<<<< HEAD", "ours", "||||||| base", "old", "=======", "theirs", ">>>>>>> branch" }
end

t.describe("jumps conflict targets", function()
  t.it("stops on each of the four marker types", function()
    local lines = make_sut()

    local start = conflicts.target(lines, 1, 1, 1)
    local base = conflicts.target(lines, start, 1, 1)
    local divider = conflicts.target(lines, base, 1, 1)
    local finish = conflicts.target(lines, divider, 1, 1)

    t.eq({ 2, 4, 6, 8 }, { start, base, divider, finish })
  end)

  t.it("counts markers in reverse from the cursor", function()
    local lines = make_sut()

    local target = conflicts.target(lines, 8, -1, 2)

    t.eq(4, target)
  end)

  t.it("stays put when no marker starts a line ahead", function()
    local lines = { "<<<<<<< HEAD", "  >>>>>>> branch" }

    local target = conflicts.target(lines, 1, 1, 1)

    t.eq(nil, target)
  end)
end)

local t = require("test.testutil")
local siblings = require("pantry.jumps.core.siblings")

t.describe("jumps sibling targets", function()
  t.it("climbs through a same-start wrapper without an aligned peer", function()
    local start, parent = { 2, 4 }, { 2, 4 }
    local peers = { { 2, 4 }, { 3, 6 } }

    local settled = siblings.at_level(start, parent, peers, 1, 1)

    t.eq(false, settled)
  end)

  t.it("stays at the first level with an aligned peer", function()
    local start, parent = { 2, 4 }, { 2, 4 }
    local peers = { { 2, 4 }, { 3, 4 } }

    local _, target = siblings.at_level(start, parent, peers, 1, 1)

    t.eq(3, target)
  end)

  t.it("counts distinct preceding sibling rows", function()
    local start, parent = { 7, 4 }, { 1, 0 }
    local peers = { { 2, 4 }, { 4, 4 }, { 4, 9 }, { 7, 4 } }

    local _, target = siblings.at_level(start, parent, peers, -1, 2)

    t.eq(2, target)
  end)

  t.it("does not land on a sibling on the same row", function()
    local start, parent = { 2, 4 }, { 1, 0 }
    local peers = { { 2, 4 }, { 2, 8 } }

    local _, target = siblings.at_level(start, parent, peers, 1, 1)

    t.eq(nil, target)
  end)

  t.it("stays at the current level when the parent has a different start", function()
    local start, parent = { 2, 4 }, { 1, 0 }
    local peers = { { 2, 4 }, { 3, 6 } }

    local _, target = siblings.at_level(start, parent, peers, 1, 1)

    t.eq(3, target)
  end)
end)

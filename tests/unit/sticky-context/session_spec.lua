local t = require("test.testutil")
local layers = require("tests.helpers.sticky_layers")

local facts = layers("core.facts")
local wording = layers("present.wording")
local breakpoints = layers("core.breakpoints")
local search_matches = layers("core.search_matches")

t.describe("sticky-context session facts", function()
  t.it("counts breakpoint signs on the function's first and last lines but not outside", function()
    local block = { line = 4, last = 9 }
    local signs = { { lnum = 3 }, { lnum = 4 }, { lnum = 9 }, { lnum = 10 } }

    local count = breakpoints.count(signs, block)

    t.eq(2, count)
  end)

  t.it("shows matches inside the function as a share of all buffer matches", function()
    local block = { line = 4, last = 7 }
    local lines = { 2, 4, 7, 7, 9 }

    local inside, total = 0, 0
    for _, line in ipairs(lines) do
      inside, total = search_matches.add(block, line, inside, total)
    end
    local shown = facts.choose({ search_matches = search_matches.result(inside, total) }, {})

    t.eq("3 of 5 matches", wording.of(shown[1]))
  end)
end)

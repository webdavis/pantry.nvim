local t = require("test.testutil")
local measure = require("tests.helpers.sticky_layers")("core.coverage")

t.describe("sticky-context coverage measurement", function()
  t.it("uses the old line numbers after an edit above the function", function()
    local lines = { [4] = true, [5] = false }
    local span = { line = 2, last = 4 }
    local hunks = { { 2, 2, 1, 0 } }

    local result = measure(lines, span, hunks)

    t.eq({ covered = 1, total = 2 }, result)
  end)

  t.it("withholds coverage when a deletion took place inside the function", function()
    local lines = { [4] = true, [5] = false }
    local span = { line = 3, last = 7 }
    local hunks = { { 5, 1, 4, 0 } }

    local result = measure(lines, span, hunks)

    t.eq(nil, result)
  end)
end)

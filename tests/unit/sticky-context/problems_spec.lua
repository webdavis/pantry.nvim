local t = require("test.testutil")
local problems = require("pantry.sticky-context.read.problems")

local ERROR, WARN, HINT = 1, 2, 4

t.describe("sticky-context problems", function()
  t.it("counts the errors and warnings inside the lines of a block", function()
    local diagnostics = {
      { lnum = 2, severity = ERROR },
      { lnum = 4, severity = WARN },
      { lnum = 4, severity = HINT },
      { lnum = 9, severity = ERROR },
    }

    local found = problems.count(diagnostics, { line = 3, last = 6 })

    t.eq({ errors = 1, warnings = 1 }, found)
  end)
end)

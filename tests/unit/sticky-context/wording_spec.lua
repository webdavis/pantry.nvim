local t = require("test.testutil")
local wording = require("tests.helpers.sticky_layers")("present.wording")

t.describe("sticky-context fact wording", function()
  t.it("counts the problems by severity", function()
    local fact = { name = "problems", value = { errors = 2, warnings = 1 } }

    t.eq("2 errors · 1 warning", wording.of(fact))
  end)

  t.it("counts the notes by word", function()
    local fact = { name = "notes", value = { todo = 2, fixme = 1 } }

    t.eq("2 TODO · 1 FIXME", wording.of(fact))
  end)
end)

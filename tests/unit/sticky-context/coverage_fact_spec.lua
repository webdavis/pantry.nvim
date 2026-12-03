local t = require("test.testutil")
local load = require("tests.helpers.sticky_layers")
local facts = load("core.facts")
local wording = load("present.wording")

t.describe("sticky-context coverage fact", function()
  t.it("turns a low percentage yellow and leaves one at its limit calm", function()
    local low = { coverage = { covered = 41, total = 100 } }
    local enough = { coverage = { covered = 4, total = 5 } }
    local limits = { coverage = 80 }

    local warning = facts.choose(low, limits)[1]
    local calm = facts.choose(enough, limits)[1]

    t.eq({ "41% covered", "warn" }, { wording.of(warning), warning.trouble })
    t.eq({ "80% covered" }, { wording.of(calm), calm.trouble })
  end)

  t.it("says what the latest test run reached when the report was partial", function()
    local values = { coverage = { covered = 3, total = 7, partial = true } }

    local fact = facts.choose(values, { coverage = 80 })[1]

    t.eq("the last test run reached 3 of 7 lines", wording.of(fact))
  end)

  t.it("says the run did not reach an unvisited function", function()
    local values = { coverage = { covered = 0, total = 7 } }

    local fact = facts.choose(values, { coverage = 80 })[1]

    t.eq("the last test run did not reach it", wording.of(fact))
  end)

  t.it("leaves no coverage fact when every measured line ran", function()
    local values = { coverage = { covered = 7, total = 7 } }

    local chosen = facts.choose(values, { coverage = 80 })

    t.eq({}, chosen)
  end)
end)

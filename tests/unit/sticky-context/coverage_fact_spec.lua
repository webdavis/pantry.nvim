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
end)

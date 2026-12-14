local t = require("test.testutil")
local diff = require("pantry.ansible.results.core.diff")
local eq = t.eq

t.describe("ansible result diff", function()
  t.it("a reported diff gives the lines before and after", function()
    local sides = diff.sides({
      { before = "bantime = 10m\n", after = "bantime = 1h\n", before_header = "/etc/jail.local" },
    })

    eq({ before = { "bantime = 10m" }, after = { "bantime = 1h" }, header = "/etc/jail.local" }, sides)
  end)

  t.it("a diff of a state shows the state on each side", function()
    local sides = diff.sides({ before = { state = "absent" }, after = { state = "file" } })

    eq({ "{", '  state = "absent"', "}" }, sides.before)
    eq({ "{", '  state = "file"', "}" }, sides.after)
  end)

  t.it("a prepared diff is kept as it is", function()
    eq({ prepared = { "--- a", "+++ b" } }, diff.sides({ { prepared = "--- a\n+++ b" } }))
  end)

  t.it("no diff or an empty one gives nothing", function()
    eq({ nil, nil }, { diff.sides(nil), diff.sides({}) })
  end)
end)

local t = require("test.testutil")
local facts = require("tests.helpers.sticky_layers")("core.facts")

local LIMITS = { nesting = 5, complexity = 12, exits = 6 }

local names_of = function(chosen)
  local names = {}
  for index, fact in ipairs(chosen) do
    names[index] = fact.name
  end
  return names
end

t.describe("sticky-context facts", function()
  t.it("puts trouble first and calm facts last", function()
    local values = { lines = 18, notes = { todo = 1, fixme = 0 }, problems = { errors = 2, warnings = 0 } }

    local chosen = facts.choose(values, LIMITS)

    t.eq({ "problems", "notes", "size" }, names_of(chosen))
  end)
end)

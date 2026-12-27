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

  t.it("leaves out the last change and a calm change rate unless history is on", function()
    local values = { history = { times = { 900, 800 }, author = "Stephen" } }
    local limits = { commits = 5 }

    local hidden = facts.choose(values, limits, 1000)
    local shown = facts.choose(values, limits, 1000, { history = true })

    t.eq({}, names_of(hidden))
    t.eq({ "last_change", "commits" }, names_of(shown))
  end)

  t.it("warns about frequent changes even with history off", function()
    local values = { history = { times = { 900, 800 }, author = "Stephen" } }

    local chosen = facts.choose(values, { commits = 2 }, 1000)

    t.eq({ "commits" }, names_of(chosen))
  end)

  t.it("turns nesting yellow at its limit and leaves it out below", function()
    local deep, shallow = { depth = 5 }, { depth = 4 }

    local chosen = { facts.choose(deep, LIMITS)[1], facts.choose(shallow, LIMITS)[1] }

    t.eq({ name = "nesting", value = 5, trouble = "warn" }, chosen[1])
    t.eq(nil, chosen[2])
  end)

  t.it("shows complexity only past its limit", function()
    local tangled, plain = { branches = 12 }, { branches = 11 }

    local chosen = { facts.choose(tangled, LIMITS)[1], facts.choose(plain, LIMITS)[1] }

    t.eq({ name = "complexity", value = 13, trouble = "warn" }, chosen[1])
    t.eq(nil, chosen[2])
  end)

  t.it("shows the exit points only past their limit", function()
    local scattered, few = { returns = 7 }, { returns = 6 }

    local chosen = { facts.choose(scattered, LIMITS)[1], facts.choose(few, LIMITS)[1] }

    t.eq({ name = "exits", value = 7, trouble = "warn" }, chosen[1])
    t.eq(nil, chosen[2])
  end)

  t.it("names the functions above and below, after the size", function()
    local values = { lines = 4, neighbours = { above = "setup", below = "teardown" } }

    local chosen = facts.choose(values, LIMITS)

    t.eq({ "size", "neighbours" }, names_of(chosen))
  end)

  t.it("gives the place of a list item and the count of its keys in data", function()
    local values = { item = { index = 3, count = 12 }, keys = 7 }

    local chosen = facts.choose(values, LIMITS)

    t.eq({ "item", "keys" }, names_of(chosen))
  end)

  t.it("gives the words and the tasks of a Markdown section", function()
    local values = { words = 212, tasks = { done = 3, total = 7 } }

    local chosen = facts.choose(values, LIMITS)

    t.eq({ "words", "tasks" }, names_of(chosen))
  end)

  t.it("puts the facts on the row of the function the cursor is in", function()
    local pinned = { { line = 1, kind = "class" }, { line = 3, kind = "function" }, { line = 5, kind = "loop" } }

    local row = facts.row(pinned)

    t.eq(2, row)
  end)

  t.it("puts the facts on the row nearest the cursor when no function is pinned", function()
    local pinned = { { line = 1, kind = "key" }, { line = 2, kind = "data" } }

    local row = facts.row(pinned)

    t.eq(2, row)
  end)
end)

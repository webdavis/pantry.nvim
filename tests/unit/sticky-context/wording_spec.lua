local t = require("test.testutil")
local wording = require("tests.helpers.sticky_layers")("present.wording")

t.describe("sticky-context fact wording", function()
  t.it("counts the problems by severity", function()
    local fact = { name = "problems", value = { errors = 2, warnings = 1 } }

    local label = wording.of(fact)

    t.eq("2 errors · 1 warning", label)
  end)

  t.it("counts the notes by word", function()
    local fact = { name = "notes", value = { todo = 2, fixme = 1 } }

    local label = wording.of(fact)

    t.eq("2 TODO · 1 FIXME", label)
  end)

  t.it("words the shape facts that pass a limit", function()
    local shapes = {
      { name = "nesting", value = 6 },
      { name = "complexity", value = 13 },
      { name = "exits", value = 7 },
    }

    local words = vim.tbl_map(wording.of, shapes)

    t.eq({ "nesting 6", "complexity 13", "7 exit points" }, words)
  end)

  t.it("words the size in lines", function()
    local fact = { name = "size", value = 18 }

    local label = wording.of(fact)

    t.eq("18 lines", label)
  end)

  t.it("leaves out the missing neighbour", function()
    local fact = { name = "neighbours", value = { below = "teardown" } }

    local label = wording.of(fact)

    t.eq("↓ teardown", label)
  end)

  t.it("puts one space between the two neighbours", function()
    local fact = { name = "neighbours", value = { above = "setup", below = "teardown" } }

    local label = wording.of(fact)

    t.eq("↑ setup ↓ teardown", label)
  end)

  t.it("words the facts of a data file", function()
    local data = {
      { name = "item", value = { index = 3, count = 12 } },
      { name = "keys", value = 7 },
    }

    local words = vim.tbl_map(wording.of, data)

    t.eq({ "item 3 of 12", "7 keys" }, words)
  end)

  t.it("words the facts of a Markdown section", function()
    local section = {
      { name = "words", value = 212 },
      { name = "tasks", value = { done = 3, total = 7 } },
    }

    local words = vim.tbl_map(wording.of, section)

    t.eq({ "212 words", "3 of 7 tasks" }, words)
  end)
end)

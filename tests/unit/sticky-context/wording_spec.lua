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

  t.it("words the shape facts that pass a limit", function()
    local shapes = {
      { name = "nesting", value = 6 },
      { name = "complexity", value = 13 },
      { name = "exits", value = 7 },
    }

    local words = vim.tbl_map(wording.of, shapes)

    t.eq({ "nesting 6", "complexity 13", "7 exit points" }, words)
  end)

  t.it("words the size and the neighbours, leaving out a missing side", function()
    local size = { name = "size", value = 18 }
    local neighbours = { name = "neighbours", value = { below = "teardown" } }

    t.eq({ "18 lines", "↓ teardown" }, { wording.of(size), wording.of(neighbours) })
  end)

  t.it("words the facts of data and Markdown", function()
    local data = {
      { name = "item", value = { index = 3, count = 12 } },
      { name = "keys", value = 7 },
      { name = "words", value = 212 },
      { name = "tasks", value = { done = 3, total = 7 } },
    }

    local words = vim.tbl_map(wording.of, data)

    t.eq({ "item 3 of 12", "7 keys", "212 words", "3 of 7 tasks" }, words)
  end)
end)

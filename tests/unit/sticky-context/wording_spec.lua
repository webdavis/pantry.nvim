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

    t.eq("before teardown", label)
  end)

  t.it("names the neighbours in plain words", function()
    local fact = { name = "neighbours", value = { above = "setup", below = "teardown" } }

    local label = wording.of(fact)

    t.eq("after setup, before teardown", label)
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

  t.it("names the callers, each one until the list is cut short", function()
    local fact = { name = "callers", value = { count = 3, files = 1, names = { "run_checks", "load", "main" } } }

    local labels = { wording.of(fact), wording.of(fact, { names = 1 }) }

    t.eq({ "callers run_checks, load, main", "callers run_checks +2" }, labels)
  end)

  t.it("counts the callers when none of them has a name", function()
    local fact = { name = "callers", value = { count = 2, files = 1, names = {} } }

    local label = wording.of(fact)

    t.eq("2 callers", label)
  end)

  t.it("names the calls, each one until the list is cut short", function()
    local fact = { name = "callees", value = { "ping", "send_to_pns" } }

    local labels = { wording.of(fact), wording.of(fact, { names = 1 }) }

    t.eq({ "calls ping, send_to_pns", "calls ping +1" }, labels)
  end)

  t.it("marks uncommitted lines with the git icon", function()
    local fact = { name = "uncommitted", value = { added = 4, removed = 1 } }

    local label = wording.of(fact, { icons = true })

    t.eq("\u{e702} +4 −1", label)
  end)

  t.it("marks a passing, failing and stale test with the test icon", function()
    local results = {
      { name = "test_result", value = "passed" },
      { name = "test_result", value = "failed", trouble = "error" },
      { name = "test_result", value = "stale", trouble = "warn" },
    }

    local labels = vim.tbl_map(function(fact)
      return wording.of(fact, { icons = true })
    end, results)

    t.eq({ "\u{f0c3} \u{f00c}", "\u{f0c3} \u{f00d}", "\u{f0c3} \u{f00d} stale" }, labels)
  end)

  t.it("colours the names, the counts and the words of a fact apart", function()
    local fact = { name = "callers", value = { count = 2, files = 1, names = { "run_checks" } } }

    local parts = wording.parts(fact, { names = 1 })

    t.eq({
      { "callers ", "PantryStickyContextFactWord" },
      { "run_checks", "PantryStickyContextFactCallers" },
      { " +1", "PantryStickyContextFactWord" },
    }, parts)
  end)

  t.it("colours a failing test mark apart from a passing one", function()
    local passed = wording.parts({ name = "test_result", value = "passed" }, { icons = true })
    local failed = wording.parts({ name = "test_result", value = "failed", trouble = "error" }, { icons = true })

    t.eq({ "PantryStickyContextFactPassed", "PantryStickyContextFactFailed" }, { passed[2][2], failed[2][2] })
  end)

  t.it("colours the added and removed counts", function()
    local parts = wording.parts({ name = "uncommitted", value = { added = 4, removed = 1 } }, { icons = true })

    t.eq({
      { "\u{e702} ", "PantryStickyContextFactGit" },
      { "+4", "PantryStickyContextFactAdded" },
      { " ", nil },
      { "−1", "PantryStickyContextFactRemoved" },
    }, parts)
  end)

  t.it("puts a count in the value colour and its unit in the word colour", function()
    local parts = wording.parts({ name = "size", value = 39 }, {})

    t.eq({ { "39", nil }, { " lines", "PantryStickyContextFactWord" } }, parts)
  end)
end)

local t = require("test.testutil")
local fact_row = require("tests.helpers.sticky_layers")("present.fact_row")

local width_of = function(text)
  return select(2, text:gsub("[^\128-\191]", ""))
end

local text_of = function(parts)
  local text = {}
  for index, part in ipairs(parts or {}) do
    text[index] = part[1]
  end
  return table.concat(text)
end

local names_of = function(facts)
  local names = {}
  for index, fact in ipairs(facts) do
    names[index] = fact.name
  end
  return names
end

local CALLERS = { name = "callers", value = { count = 3, files = 1, names = { "run_checks", "load", "main" } } }
local CALLEES = { name = "callees", value = { "ping", "send_to_pns" } }
local UNCOMMITTED = { name = "uncommitted", value = { added = 4, removed = 1 } }
local PASSED = { name = "test_result", value = "passed" }
local SIZE = { name = "size", value = 39 }

t.describe("sticky-context fact row", function()
  t.it("orders the facts from the most useful and keeps trouble beside the line", function()
    local chosen = {
      { name = "problems", value = { errors = 1, warnings = 0 }, trouble = "error" },
      { name = "notes", value = { todo = 1, fixme = 0 } },
      SIZE,
      PASSED,
      UNCOMMITTED,
      CALLEES,
      CALLERS,
    }

    local split = fact_row.split(chosen)

    t.eq({ "problems" }, names_of(split.beside))
    t.eq({ "callers", "callees", "uncommitted", "test_result", "size", "notes" }, names_of(split.row))
  end)

  t.it("leaves what a function takes to its pinned line", function()
    local chosen = { { name = "arguments", value = { { position = 1 } } }, SIZE }

    local split = fact_row.split(chosen)

    t.eq({ "size" }, names_of(split.row))
  end)

  t.it("starts with the function's name and puts a dot between the facts", function()
    local parts = fact_row.fit("main", { CALLERS, SIZE }, 80, { width_of = width_of })

    t.eq("main: callers run_checks, load, main · 39 lines", text_of(parts))
    t.eq({ "main: ", "PantryStickyContextFactName" }, parts[1])
  end)

  t.it("drops the least useful facts until the rest fit", function()
    local facts = { CALLEES, UNCOMMITTED, SIZE }

    local parts = fact_row.fit("main", facts, 36, { width_of = width_of })

    t.eq("main: calls ping +1 · git +4 −1", text_of(parts))
  end)

  t.it("shortens the name lists, the least useful first, before it drops a fact", function()
    local facts = { CALLERS, CALLEES, SIZE }
    local fit = function(columns)
      return text_of(fact_row.fit("main", facts, columns, { width_of = width_of }))
    end

    local shown = { fit(73), fit(63), fit(62), fit(54), fit(53) }

    t.eq({
      "main: callers run_checks, load, main · calls ping, send_to_pns · 39 lines",
      "main: callers run_checks, load, main · calls ping +1 · 39 lines",
      "main: callers run_checks +2 · calls ping +1 · 39 lines",
      "main: callers run_checks +2 · calls ping +1 · 39 lines",
      "main: callers run_checks +2 · calls ping +1",
    }, shown)
  end)

  t.it("shows no row when not even one fact fits", function()
    t.eq(nil, fact_row.fit("main", { SIZE }, 10, { width_of = width_of }))
  end)

  t.it("shows no row when there are no facts", function()
    t.eq(nil, fact_row.fit("main", {}, 80, { width_of = width_of }))
  end)
end)

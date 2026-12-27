local t = require("test.testutil")
local fact_row = require("tests.helpers.sticky_layers")("present.fact_row")
local wording = require("tests.helpers.sticky_layers")("present.wording")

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

  t.it("puts a failing or stale test at the very front of the row", function()
    local failed = { name = "test_result", value = "failed", trouble = "error" }
    local stale = { name = "test_result", value = "stale", trouble = "warn" }

    local first = { fact_row.split({ SIZE, CALLERS, failed }).row[1], fact_row.split({ SIZE, CALLERS, stale }).row[1] }

    t.eq({ failed, stale }, first)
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

  t.it("shortens the longest name list a name at a time before it drops a fact", function()
    local facts = { CALLERS, CALLEES, SIZE }
    local fit = function(columns)
      return text_of(fact_row.fit("main", facts, columns, { width_of = width_of }))
    end

    local shown = { fit(73), fit(72), fit(67), fit(58), fit(54) }

    t.eq({
      "main: callers run_checks, load, main · calls ping, send_to_pns · 39 lines",
      "main: callers run_checks, load +1 · calls ping, send_to_pns · 39 lines",
      "main: callers run_checks, load +1 · calls ping +1 · 39 lines",
      "main: callers run_checks +2 · calls ping +1 · 39 lines",
      "main: callers run_checks +2 · calls ping +1 · 39 lines",
    }, shown)
  end)

  t.it("gives the lists their names back when a fact drops", function()
    local parts = fact_row.fit("main", { CALLERS, CALLEES, SIZE }, 42, { width_of = width_of })

    t.eq("main: callers run_checks, load, main", text_of(parts))
  end)

  t.it("fits every width without cutting a name, shortening lists before it drops facts", function()
    local names = function(count, stem)
      local list = {}
      for index = 1, count do
        list[index] = stem .. index
      end
      return list
    end
    local name = ("a"):rep(60)
    for _, count in ipairs({ 1, 3, 40 }) do
      local callers = { name = "callers", value = { count = count, files = 1, names = names(count, "größe_") } }
      local callees = { name = "callees", value = names(3, "日本語_") }
      local doc = { name = "doc", value = "Checks hosts." }
      local facts = { callers, callees, UNCOMMITTED, SIZE, doc }
      local whole = {}
      for _, list in ipairs({ callers.value.names, callees.value }) do
        for _, each in ipairs(list) do
          whole[each] = true
        end
      end
      local shown_before, chars_before = 0, 0
      for columns = 30, 200 do
        for _, function_name in ipairs({ "main", name }) do
          local parts = fact_row.fit(function_name, facts, columns, { width_of = width_of })
          local used = parts and fact_row.columns(parts, width_of) or 0
          t.eq(true, used <= columns, ("%d callers at %d columns overflow"):format(count, columns))
          for _, part in ipairs(parts or {}) do
            if part[2] == "PantryStickyContextFactCallers" or part[2] == "PantryStickyContextFactCalls" then
              t.eq(true, whole[part[1]], ("%q is not a whole name"):format(part[1]))
            end
          end
          if function_name == "main" then
            local text = text_of(parts)
            local shown = parts and select(2, text:gsub(" · ", "")) + 1 or 0
            t.eq(true, shown >= shown_before and (shown > shown_before or #text >= chars_before))
            shown_before, chars_before = shown, shown > shown_before and 0 or #text
            local next_facts = { unpack(facts, 1, math.min(shown + 1, 4)) }
            local smallest = width_of("main: ") + 3 * (#next_facts - 1)
            for _, fact in ipairs(next_facts) do
              smallest = smallest + width_of(wording.of(fact, { names = 1 }))
            end
            t.eq(
              false,
              shown < 4 and smallest <= columns,
              ("a fact dropped at %d columns with room left"):format(columns)
            )
          end
        end
      end
    end
  end)

  t.it("adds the doc comment when shortening a list left room beside every other fact", function()
    local callers =
      { name = "callers", value = { count = 2, files = 1, names = { "a_caller", "b_caller_with_a_very_long_name" } } }
    local doc = { name = "doc", value = "Ok." }

    local text = text_of(fact_row.fit("main", { callers, SIZE, doc }, 42, { width_of = width_of }))

    t.eq("main: callers a_caller +1 · 39 lines · Ok.", text)
  end)

  t.it("shows the doc comment only when every other fact fits in full", function()
    local doc = { name = "doc", value = "Checks hosts." }
    local fit = function(columns)
      return text_of(fact_row.fit("main", { CALLERS, CALLEES, SIZE, doc }, columns, { width_of = width_of }))
    end

    local shown = { fit(89), fit(88), text_of(fact_row.fit("main", { doc }, 10, { width_of = width_of })) }

    t.eq({
      "main: callers run_checks, load, main · calls ping, send_to_pns · 39 lines · Checks hosts.",
      "main: callers run_checks, load, main · calls ping, send_to_pns · 39 lines",
      "",
    }, shown)
  end)

  t.it("shows no row when not even one fact fits", function()
    t.eq(nil, fact_row.fit("main", { SIZE }, 10, { width_of = width_of }))
  end)

  t.it("shows no row when there are no facts", function()
    t.eq(nil, fact_row.fit("main", {}, 80, { width_of = width_of }))
  end)
end)

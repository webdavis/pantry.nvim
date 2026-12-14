local t = require("test.testutil")
local cut = require("pantry.foyer.cut")
local eq = t.eq

t.describe("foyer cut", function()
  local sizes = function(...)
    return vim.tbl_map(function(count)
      return { count = count }
    end, { ... })
  end

  t.it("a block that fits keeps every row and its blank lines", function()
    eq({ gaps = true, shown = { 3, 2 } }, cut.plan(sizes(3, 2), 30, true))
  end)

  t.it("three changes, three recent files, three tasks and four pins fit 80x24 with the footer", function()
    eq({ gaps = false, shown = { 3, 3, 3, 4 } }, cut.plan(sizes(3, 3, 3, 4), 22, true))
  end)

  t.it("the longest section is cut first, keeping a row that tells how many more", function()
    local sections = { { count = 13, cap = 9 }, { count = 3 } }

    eq({ gaps = false, shown = { 5, 3 } }, cut.plan(sections, 14, true))
  end)

  t.it("a section is never cut below one row, nor below the rows it kept", function()
    local sections = { { count = 5, keep = 5 }, { count = 5 } }

    eq({ gaps = false, shown = { 5, 1 } }, cut.plan(sections, 4, false))
  end)

  t.it("a section of two rows is left whole, as a row telling one more would save nothing", function()
    eq({ gaps = false, shown = { 2 } }, cut.plan(sizes(2), 2, false))
  end)

  t.it("the blank lines kept from an earlier draw stay", function()
    eq({ gaps = true, shown = { 1 } }, cut.plan(sizes(1), 4, false, true))
  end)

  local section = function(title, count, cap)
    local rows = {}
    for index = 1, count do
      rows[index] = { text = title .. index }
    end
    return { title = title, rows = rows, cap = cap }
  end

  local fit = function(sections, view, height)
    return cut.fit(sections, vim.tbl_extend("force", { expanded = {}, shown = {} }, view or {}), height, false)
  end

  t.it("a section is cut to its cap, unless it was shown whole", function()
    local sections = { section("Changed", 5, 2) }

    eq({ 2 }, fit(sections, {}, 30).shown)
    eq({ 5 }, fit(sections, { expanded = { Changed = true } }, 30).shown)
  end)

  t.it("a redraw never cuts below the rows it showed before, and keeps its blank lines", function()
    local sections = { section("Changed", 5), section("Recent", 5) }

    local planned = fit(sections, { shown = { Changed = 5 }, gaps = true }, 12)

    eq({ gaps = true, shown = { 5, 1 } }, planned)
  end)

  t.it("room kept for tasks on their way comes before the project files and is not a section", function()
    local sections = { section("Changed", 4), section("Project files", 4) }

    local planned = fit(sections, { reserve = 2 }, 10)

    eq({ gaps = false, shown = { 1, 1 } }, planned)
    eq({ gaps = false, shown = { 2, 2 } }, fit(sections, {}, 10))
  end)
end)

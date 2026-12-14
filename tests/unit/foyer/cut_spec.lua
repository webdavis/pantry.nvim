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
end)

local t = require("test.testutil")
local header = require("tests.helpers.sticky_layers")("present.header")

local texts_of = function(rows)
  local texts = {}
  for index, row in ipairs(rows) do
    texts[index] = row.text
  end
  return texts
end

t.describe("sticky-context header", function()
  t.it("puts each number in the gutter before its line", function()
    local lines = { { number = 12, text = "function M.run()" }, { number = 3, text = "  if ready then" } }

    local rows = header.rows(lines, { gutter = 4, width = 6, hidden = 0 })

    t.eq({ " 12 function M.run()", "  3   if ready then", "    ▼▼" }, texts_of(rows))
  end)

  t.it("ends with a row of teeth as wide as the window", function()
    local lines = { { number = 3, text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 4, width = 10, hidden = 2 })

    t.eq({ "  3 function M.run()", " +2 ▼▼▼▼▼▼" }, texts_of(rows))
  end)

  t.it("shows no header when no line is pinned", function()
    t.eq({}, header.rows({}, { gutter = 4, width = 10, hidden = 0 }))
  end)

  t.it("marks where the number sits in each row", function()
    local lines = { { number = 12, text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 5, width = 8, hidden = 1 })

    t.eq({ { from = 2, to = 4 }, { from = 2, to = 4 } }, { rows[1].number, rows[2].number })
  end)

  t.it("leaves out a number that does not fit the gutter", function()
    local lines = { { number = 120, text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 3, width = 5, hidden = 0 })

    t.eq({ "   function M.run()", "   ▼▼" }, texts_of(rows))
  end)

  t.it("moves each colour of a line past the gutter", function()
    local keyword = { from = 0, to = 8, group = "@keyword" }
    local lines = { { number = 3, text = "function M.run()", colours = { keyword } } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = 0 })

    t.eq({ { from = 4, to = 12, group = "@keyword" } }, rows[1].colours)
  end)

  t.it("gives the teeth row no line colours", function()
    local lines = { { number = 3, text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = 0 })

    t.eq({}, rows[2].colours)
  end)

  t.it("marks where each tooth sits in the last row", function()
    local lines = { { number = 3, text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 4, width = 6, hidden = 0 })

    t.eq({ { from = 4, to = 7 }, { from = 7, to = 10 } }, rows[2].teeth)
  end)

  t.it("cuts the columns that are scrolled off the left, and moves the colours with them", function()
    local keyword = { from = 8, to = 16, group = "@keyword" }
    local lines = { { number = 3, text = "M.run = function()", colours = { keyword }, cut = 6 } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = 0 })

    t.eq({ "  3 = function()", { from = 6, to = 14, group = "@keyword" } }, { rows[1].text, rows[1].colours[1] })
  end)

  t.it("drops a colour that is scrolled off the left", function()
    local name = { from = 0, to = 5, group = "@variable" }
    local lines = { { number = 3, text = "M.run = function()", colours = { name }, cut = 6 } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = 0 })

    t.eq({}, rows[1].colours)
  end)

  t.it("starts at the supplied byte offset without dropping the next multibyte character", function()
    local lines = { { number = 3, text = "één = twee", cut = 2 } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = 0 })

    t.eq("  3 én = twee", rows[1].text)
  end)

  t.it("marks the number of the line that opens the lit block", function()
    local lines =
      { { line = 4, number = 8, text = "function M.run()" }, { line = 9, number = 3, text = "  if ready then" } }

    local rows = header.rows(lines, { gutter = 4, width = 6, hidden = 0, lit = 9 })

    t.eq({ false, true }, { rows[1].lit, rows[2].lit })
  end)

  t.it("adds the trouble beside the row it rides on and marks its colour", function()
    local lines = { { number = 3, text = "run()" } }
    local facts = { row = 1, beside = { { parts = { { "2 errors", "PantryStickyContextFactError" } } } } }

    local rows = header.rows(lines, { gutter = 4, width = 20, hidden = 0, facts = facts })

    t.eq("  3 run()  2 errors", rows[1].text)
    t.eq({ { from = 11, to = 19, group = "PantryStickyContextFactError" } }, rows[1].spans)
  end)

  t.it("puts the fact row between the pinned lines and the teeth, its band exactly as wide as the teeth", function()
    local lines = { { number = 3, text = "run()" } }
    local line = { parts = { { "run: ", "PantryStickyContextFactName" }, { "9" }, { " lines", "W" } }, columns = 12 }
    local facts = { row = 1, beside = {}, line = line }

    local rows = header.rows(lines, { gutter = 4, width = 20, hidden = 0, facts = facts })
    local teeth = rows[3].teeth

    t.eq({ "  3 run()", "    run: 9 lines    ", "    " .. ("▼"):rep(16) }, texts_of(rows))
    t.eq({ from = 4, to = 20 }, rows[2].band)
    t.eq({ 4, 16 }, { teeth[1].from, #teeth })
    t.eq({
      { from = 4, to = 9, group = "PantryStickyContextFactName" },
      { from = 10, to = 16, group = "W" },
    }, rows[2].spans)
  end)

  t.it("draws no fact row and no band when there are no facts", function()
    local lines = { { number = 3, text = "run()" } }
    local facts = { row = 1, beside = {} }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = 0, facts = facts })

    t.eq({ "  3 run()", "    ▼▼▼▼" }, texts_of(rows))
    t.eq({ nil, nil }, { rows[1].band, rows[2].band })
  end)
end)

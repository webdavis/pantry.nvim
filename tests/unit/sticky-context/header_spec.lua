local t = require("test.testutil")
local header = require("pantry.sticky-context.present.header")

local texts_of = function(rows)
  local texts = {}
  for index, row in ipairs(rows) do
    texts[index] = row.text
  end
  return texts
end

t.describe("sticky-context header", function()
  t.it("puts each number in the gutter before its line", function()
    local lines = { { number = "12", text = "function M.run()" }, { number = "3", text = "  if ready then" } }

    local rows = header.rows(lines, { gutter = 4, width = 6, hidden = "" })

    t.eq({ " 12 function M.run()", "  3   if ready then", "    ▼▼" }, texts_of(rows))
  end)

  t.it("ends with a row of teeth as wide as the window", function()
    local lines = { { number = "3", text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 4, width = 10, hidden = "+2" })

    t.eq({ "  3 function M.run()", " +2 ▼▼▼▼▼▼" }, texts_of(rows))
  end)

  t.it("shows no header when no line is pinned", function()
    t.eq({}, header.rows({}, { gutter = 4, width = 10, hidden = "" }))
  end)

  t.it("marks where the number sits in each row", function()
    local lines = { { number = "12", text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 5, width = 8, hidden = "+1" })

    t.eq({ { from = 2, to = 4 }, { from = 2, to = 4 } }, { rows[1].number, rows[2].number })
  end)

  t.it("leaves out a number that does not fit the gutter", function()
    local lines = { { number = "120", text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 3, width = 5, hidden = "" })

    t.eq({ "   function M.run()", "   ▼▼" }, texts_of(rows))
  end)

  t.it("moves each colour of a line past the gutter", function()
    local keyword = { from = 0, to = 8, group = "@keyword" }
    local lines = { { number = "3", text = "function M.run()", colours = { keyword } } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = "" })

    t.eq({ { from = 4, to = 12, group = "@keyword" } }, rows[1].colours)
  end)

  t.it("gives the teeth row no line colours", function()
    local lines = { { number = "3", text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = "" })

    t.eq({}, rows[2].colours)
  end)

  t.it("marks where each tooth sits in the last row", function()
    local lines = { { number = "3", text = "function M.run()" } }

    local rows = header.rows(lines, { gutter = 4, width = 6, hidden = "" })

    t.eq({ { from = 4, to = 7 }, { from = 7, to = 10 } }, rows[2].teeth)
  end)

  t.it("marks the teeth of a window that is not the current one", function()
    local lines = { { number = "3", text = "function M.run()" } }

    local current = header.rows(lines, { gutter = 4, width = 6, hidden = "", active = true })
    local other = header.rows(lines, { gutter = 4, width = 6, hidden = "", active = false })

    t.eq({ true, false }, { current[2].active, other[2].active })
  end)

  t.it("cuts the columns that are scrolled off the left, and moves the colours with them", function()
    local keyword = { from = 8, to = 16, group = "@keyword" }
    local lines = { { number = "3", text = "M.run = function()", colours = { keyword } } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = "", leftcol = 6 })

    t.eq({ "  3 = function()", { from = 6, to = 14, group = "@keyword" } }, { rows[1].text, rows[1].colours[1] })
  end)

  t.it("drops a colour that is scrolled off the left", function()
    local name = { from = 0, to = 5, group = "@variable" }
    local lines = { { number = "3", text = "M.run = function()", colours = { name } } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = "", leftcol = 6 })

    t.eq({}, rows[1].colours)
  end)

  t.it("counts a multibyte character as one column when it cuts", function()
    local lines = { { number = "3", text = "één = twee" } }

    local rows = header.rows(lines, { gutter = 4, width = 8, hidden = "", leftcol = 4 })

    t.eq("  3 = twee", rows[1].text)
  end)
end)

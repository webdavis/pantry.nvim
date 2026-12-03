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
end)

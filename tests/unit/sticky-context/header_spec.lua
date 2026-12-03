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

    local rows = header.rows(lines, { gutter = 4, width = 30, hidden = "" })

    t.eq({ " 12 function M.run()", "  3   if ready then" }, { rows[1].text, rows[2].text })
  end)
end)

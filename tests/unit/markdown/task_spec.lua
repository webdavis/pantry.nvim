local t = require("test.testutil")
local task = require("pantry.markdown.core.task")
local eq = t.eq

local cases = {
  { "a plain line becomes a task", "write tests", 6, "- [ ] write tests", 12 },
  { "a plain line keeps its indent", "  write tests", 2, "  - [ ] write tests", 8 },
  { "an empty line becomes an empty task", "", 0, "- [ ] ", 6 },
  { "a dash item gains a box", "- item", 6, "- [ ] item", 10 },
  { "a star item gains a box", "* item", 2, "* [ ] item", 6 },
  { "a plus item gains a box", "+ item", 3, "+ [ ] item", 7 },
  { "a numbered item with a dot gains a box", "1. item", 3, "1. [ ] item", 7 },
  { "a numbered item with a paren gains a box", "12) item", 4, "12) [ ] item", 8 },
  { "a nested item keeps its indent", "    - item", 6, "    - [ ] item", 10 },
  { "an open task is checked", "- [ ] todo", 6, "- [x] todo", 6 },
  { "a checked task is opened", "- [x] done", 6, "- [ ] done", 6 },
  { "a task checked with a capital X is opened", "* [X] done", 6, "* [ ] done", 6 },
  { "a numbered task is checked", "3. [ ] todo", 7, "3. [x] todo", 7 },
  { "a dash with no space is plain text", "-item", 1, "- [ ] -item", 7 },
}

t.describe("markdown task", function()
  for _, case in ipairs(cases) do
    t.it(case[1], function()
      local _, line, col, expected_line, expected_col = unpack(case)

      local toggled, cursor = task.toggle(line, col)

      eq({ expected_line, expected_col }, { toggled, cursor })
    end)
  end
end)

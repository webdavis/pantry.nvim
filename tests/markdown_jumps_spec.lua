local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local markdown = {
  "# Title",
  "",
  "- [ ] todo",
  "- [x] done",
  "",
  "```lua",
  "print(1)",
  "```",
  "",
  "```sh",
  "- [ ] not a task",
  "```",
  "",
  "* [X] last",
}

t.describe("markdown jumps", function()
  Helpers.markdown_child()

  t.it("]` goes to the next fenced code block", function()
    j.open("markdown", markdown)
    j.at(1)
    eq(6, j.press("]`"))
    eq(10, j.press("]`"))
  end)

  t.it("[` goes to the previous fenced code block", function()
    j.open("markdown", markdown)
    j.at(14)
    eq(10, j.press("[`"))
    eq(6, j.press("[`"))
  end)

  t.it("]x goes to the next checkbox and skips code blocks", function()
    j.open("markdown", markdown)
    j.at(1)
    eq(3, j.press("]x"))
    eq(4, j.press("]x"))
    eq(14, j.press("]x"))
  end)

  t.it("[x goes to the previous checkbox", function()
    j.open("markdown", markdown)
    j.at(14)
    eq(4, j.press("[x"))
  end)

  t.it("<C-o> returns to where ]x started", function()
    j.open("markdown", markdown)
    j.at(1)
    j.press("2]x")
    eq(1, j.press("<C-o>"))
  end)

  t.it("2]x skips one checkbox", function()
    j.open("markdown", markdown)
    j.at(1)
    eq(4, j.press("2]x"))
  end)

  t.it("d]` deletes up to the next code block", function()
    j.open("markdown", markdown)
    j.at(1)
    j.press("d]`")
    eq({ "```lua" }, n.api.nvim_buf_get_lines(0, 0, 1, false))
  end)

  t.it("v]x extends the selection to the next checkbox", function()
    j.open("markdown", markdown)
    j.at(1)
    eq(3, j.press("v]x"))
  end)

  t.it("markdown keys only exist in markdown buffers", function()
    j.open("lua", { "-- - [ ] note", "local a = 1", "-- - [ ] note" })
    j.at(1)
    eq(1, j.press("]x"))
  end)
end)

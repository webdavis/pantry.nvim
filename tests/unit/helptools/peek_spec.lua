local t = require("test.testutil")

local peek = require("pantry.helptools.core.peek")

t.describe("helptools peek", function()
  t.it("finds the link under the cursor, and none beside it", function()
    local line = "See |oil-columns| and |oil.txt|."

    t.eq({ "oil-columns", "oil-columns", "oil.txt", nil }, {
      peek.link_at(line, 4),
      peek.link_at(line, 16),
      peek.link_at(line, 23),
      peek.link_at(line, 18),
    })
  end)

  t.it("takes the lines from a tag's heading, as many as fit", function()
    local lines = { "intro", "Columns                    *oil-columns*", "", "icon", "size", "more" }

    t.eq({ "Columns                    *oil-columns*", "", "icon" }, peek.excerpt(lines, "oil-columns", 3))
  end)

  t.it("gives nothing when the tag is not on the page", function()
    t.eq({}, peek.excerpt({ "text" }, "gone", 3))
  end)
end)

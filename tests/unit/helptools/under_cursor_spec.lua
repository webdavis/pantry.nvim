local t = require("test.testutil")

local under_cursor = require("pantry.helptools.core.under_cursor")

t.describe("helptools under cursor", function()
  t.it("names a setting with its full path and value", function()
    t.eq(
      { kind = "setting", name = "float.padding", value = "2" },
      under_cursor({ "float", "  float.padding = 2" }, 2, 0)
    )
  end)

  t.it("names a command, a function with its parameters, and a link under the cursor", function()
    local lines = { ":Oil", "open(dir, opts)", "    Open a folder.", "See |oil-columns| here." }

    t.eq({
      { kind = "command", name = ":Oil" },
      { kind = "function", name = "open(dir, opts)" },
      { kind = "function", name = "open(dir, opts)" },
      { kind = "link", name = "oil-columns" },
    }, {
      under_cursor(lines, 1, 0),
      under_cursor(lines, 2, 0),
      under_cursor(lines, 3, 6),
      under_cursor(lines, 4, 6),
    })
  end)

  t.it("names a section by its tag, and the page when the line holds nothing else", function()
    local lines = { "Settings                *oil.nvim-settings*", "plain words" }

    t.eq(
      { { kind = "section", name = "oil.nvim-settings" }, { kind = "page" } },
      { under_cursor(lines, 1, 0), under_cursor(lines, 2, 0) }
    )
  end)
end)

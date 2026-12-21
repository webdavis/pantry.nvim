local t = require("test.testutil")

local examples = require("pantry.helptools.core.examples")

local SETTINGS = { { path = "float.padding", default = 2, type = "number" } }

t.describe("helptools examples", function()
  t.it("gives each lua block of a page with what it changes, or marks it as not data", function()
    local lines = {
      "Setup with options: >lua",
      '    require("oil").setup({ float = { padding = 4 } })',
      "<",
      "Or only the options: >lua",
      "    {",
      "      float = { padding = 4 },",
      "    }",
      "<",
    }

    t.eq({
      { line = 2, runnable = false },
      { line = 5, runnable = true, rows = { { path = "float.padding", example = 4, default = 2 } } },
    }, examples(lines, SETTINGS))
  end)

  t.it("compares the opts of a plugin spec as the settings", function()
    local lines = {
      "With lazy.nvim: >lua",
      '    { "stevearc/oil.nvim", opts = { float = { padding = 4 } } }',
      "<",
      "With a source: >lua",
      '    { src = "https://github.com/stevearc/oil.nvim", opts = { float = { padding = 4 } } }',
      "<",
    }
    local rows = { { path = "float.padding", example = 4, default = 2 } }

    t.eq(
      { { line = 2, runnable = true, rows = rows }, { line = 5, runnable = true, rows = rows } },
      examples(lines, SETTINGS)
    )
  end)
end)

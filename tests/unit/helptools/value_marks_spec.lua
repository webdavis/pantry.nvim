local t = require("test.testutil")

local value_marks = require("pantry.helptools.core.value_marks")

t.describe("helptools value marks", function()
  t.it("marks each setting's value by its type, and nothing else", function()
    local marks = value_marks({
      'columns   = { "icon" }',
      "float",
      '  float.border  = "rounded"',
      "  float.padding = 2",
      "  float.show    = false",
      "on_attach = function",
      "label = nil",
      "open(dir, opts)",
    })

    t.eq({
      { line = 1, from = 12, to = 22, group = "Structure" },
      { line = 3, from = 18, to = 27, group = "String" },
      { line = 4, from = 18, to = 19, group = "Number" },
      { line = 5, from = 18, to = 23, group = "Boolean" },
      { line = 6, from = 12, to = 20, group = "Function" },
      { line = 7, from = 8, to = 11, group = "Constant" },
    }, marks)
  end)
end)

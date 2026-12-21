local t = require("test.testutil")

local example_value = require("pantry.helptools.core.example_value")

t.describe("helptools example value", function()
  t.it("gives the table an options example writes", function()
    t.eq(
      { columns = { "icon" }, float = { padding = 4 } },
      example_value('{ columns = { "icon" }, float = { padding = 4 } }')
    )
  end)

  t.it("gives nothing for an example that is a statement", function()
    t.eq(nil, example_value('require("oil").setup({ columns = { "icon" } })'))
  end)

  t.it("gives nothing for an example that reaches for a global", function()
    _G.helptools_example_reached = nil

    local value = example_value("{ (function() helptools_example_reached = true end)(), size = vim.o.columns }")

    t.eq({ nil, nil }, { value, _G.helptools_example_reached })
  end)

  t.it("gives nothing for an example that runs too long", function()
    t.eq(nil, example_value("{ (function() local n = 0 for i = 1, 1e7 do n = n + 1 end return n end)() }"))
  end)

  t.it("gives nothing for an example that takes too much memory", function()
    t.eq(nil, example_value('{ (function() local s = "x" for i = 1, 26 do s = s .. s end return #s end)() }'))
  end)

  t.it("gives nothing for an example that calls a string method", function()
    t.eq({ nil, "xxx" }, { example_value('{ ("x"):rep(3) }'), ("x"):rep(3) })
  end)

  t.it("reads an example that lists the fields of an options table", function()
    t.eq(
      { columns = { "icon" }, watch_for_changes = true },
      example_value('columns = { "icon" },\nwatch_for_changes = true,')
    )
  end)
end)

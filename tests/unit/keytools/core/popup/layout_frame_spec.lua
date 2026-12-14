local t = require("test.testutil")

local make_sut = function(label)
  return require("pantry.keytools.core.popup.layout").new({
    cells = vim.fn.strdisplaywidth,
    label = label or function(key)
      return key
    end,
  })
end

t.describe("keytools popup layout frame", function()
  t.it("ends with a thin line and the keys that close the popup, go back and filter, centred", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "a", desc = "Add", kind = "mapping" } }, { "<Space>" })

    t.eq({
      { { " " }, { ("─"):rep(37), "KeytoolsRule" } },
      {
        { " " },
        { "esc", "KeytoolsLegendKey" },
        { " close", "KeytoolsLegendText" },
        { "   " },
        { "backspace", "KeytoolsLegendKey" },
        { " back", "KeytoolsLegendText" },
        { "   " },
        { "/", "KeytoolsLegendKey" },
        { " filter", "KeytoolsLegendText" },
      },
    }, { unpack(shown.rows, 4) })
  end)

  t.it("is as wide as its longest row with a column to spare, and never under 30 columns", function()
    local layout = make_sut(require("pantry.keytools.core.popup.label").new(true))

    local narrow = layout.of({ { key = "a", desc = "Add", kind = "mapping" } }, { "<Space>" })
    local wide = layout.of({ { key = "a", desc = ("x"):rep(35), kind = "mapping" } }, { "<Space>" })

    t.eq({ 30, 40 }, { narrow.width, wide.width })
  end)

  t.it("is never over 44 columns, cutting a longer row with an ellipsis", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "a", desc = ("x"):rep(50), kind = "mapping" } }, { "<Space>" })

    t.eq(
      { 44, { { " " }, { "a", "KeytoolsKey" }, { "  " .. ("x"):rep(38) .. "…", "KeytoolsText" } } },
      { shown.width, shown.rows[3] }
    )
  end)

  t.it("measures and cuts text in display cells, so a wide character counts as two", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "a", desc = "x" .. ("中"):rep(25), kind = "mapping" } }, { "<Space>" })

    t.eq(
      { 44, { { " " }, { "a", "KeytoolsKey" }, { "  x" .. ("中"):rep(18) .. "…", "KeytoolsText" } } },
      { shown.width, shown.rows[3] }
    )
  end)

  t.it("leaves the owner out of the front of the group's name in the trail", function()
    local layout = make_sut()

    local shown = layout.of({}, { "<Space>", "g" }, "Snacks (Git): git")

    t.eq({ "GIT", "KeytoolsHeader" }, shown.rows[1][6])
  end)

  t.it("marks a sticky menu with a turning arrow before the group's name at the right edge", function()
    local layout = make_sut()

    local named = layout.of({}, { "<C-W>" }, "window", { page = 0, sticky = true })
    local nameless = layout.of({}, { "<C-W>" }, nil, { page = 0, sticky = true })

    t.eq({ "↻ WINDOW", "KeytoolsHeader" }, named.rows[1][4])
    t.eq({ "↻", "KeytoolsHeader" }, nameless.rows[1][4])
  end)

  t.it("draws key names through the label in the rows, the trail and the legend", function()
    local layout = make_sut(require("pantry.keytools.core.popup.label").new(true))

    local shown = layout.of({
      { key = "<CR>", desc = "Run", kind = "mapping" },
      { key = "a", desc = "Add", kind = "mapping" },
    }, { "<Space>", "g" })

    t.eq({
      { { " " }, { "␣", "KeytoolsKey" }, { " › ", "KeytoolsFaint" }, { "g", "KeytoolsKey" } },
      { { " " }, { "↵", "KeytoolsKey" }, { "  Run", "KeytoolsText" } },
      {
        { " " },
        { "⎋", "KeytoolsLegendKey" },
        { " close", "KeytoolsLegendText" },
        { "   " },
        { "⌫", "KeytoolsLegendKey" },
        { " back", "KeytoolsLegendText" },
        { "   " },
        { "/", "KeytoolsLegendKey" },
        { " filter", "KeytoolsLegendText" },
      },
    }, { shown.rows[1], shown.rows[3], shown.rows[#shown.rows] })
  end)
end)

local t = require("test.testutil")

local make_sut = function(label)
  return require("pantry.keytools.core.popup.layout").new({
    cells = vim.fn.strdisplaywidth,
    label = label or function(key)
      return key
    end,
  })
end

t.describe("keytools popup layout", function()
  t.it(
    "starts with the keys pressed so far, the group's name in capitals at the right edge, and a thin line",
    function()
      local layout = make_sut()

      local shown = layout.of({}, { "<Space>", "g" }, "git")

      t.eq({
        {
          { " " },
          { "<Space>", "KeytoolsKey" },
          { " › ", "KeytoolsFaint" },
          { "g", "KeytoolsKey" },
          { (" "):rep(23) },
          { "GIT", "KeytoolsHeader" },
        },
        { { " " }, { ("─"):rep(37), "KeytoolsRule" } },
      }, { shown.rows[1], shown.rows[2] })
    end
  )

  t.it("lists a row per key under the line, each key right-aligned to the widest key", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "]]", desc = "Run", kind = "mapping" },
      { key = "a", desc = "Add", kind = "mapping" },
    }, { "<Space>" })

    t.eq({
      { { " " }, { ("─"):rep(37), "KeytoolsRule" } },
      { { " " }, { "]]", "KeytoolsKey" }, { "  Run", "KeytoolsText" } },
      { { "  " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
    }, { shown.rows[2], shown.rows[3], shown.rows[4] })
  end)

  t.it("leaves the owner out of the front of a description", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "b", desc = "Snacks (Git): branches", kind = "mapping" } }, { "<Space>" })

    t.eq({ "  branches", "KeytoolsText" }, shown.rows[3][3])
  end)

  t.it("removes only a leading name and colon, from each description before folding", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = ",", desc = "Toggle , at end-of-line", kind = "mapping" },
      { key = ".", desc = "Toggle . at end-of-line", kind = "mapping" },
      { key = ":", desc = "Toggle : at end-of-line", kind = "mapping" },
      { key = ";", desc = "Toggle ; at end-of-line", kind = "mapping" },
      { key = "j", desc = "Harpoon: jump to file 1", kind = "mapping" },
      { key = "x", desc = "Toggle : at line start", kind = "mapping" },
    }, { "<Space>" })

    local texts = vim.tbl_map(function(row)
      return row[3] and row[3][1]
    end, { shown.rows[3], shown.rows[4], shown.rows[5] })
    t.eq({ " Toggle at end-of-line", "  jump to file 1", "  Toggle : at line start" }, texts)
  end)

  t.it("counts a single key of a nameless group as one key", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "g", kind = "group", count = 1 } }, { "<Space>" })

    t.eq({ "  \u{f07b} 1 key", "KeytoolsGroup" }, shown.rows[3][3])
  end)

  t.it("lists the keys that open another menu after the keys that run something, with a folder and the name", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "g", kind = "group", count = 2 },
      { key = "h", desc = "Harpoon", kind = "both", count = 3 },
      { key = "p", desc = "Paste", kind = "mapping" },
    }, { "<Space>" })

    t.eq({
      { { " " }, { "p", "KeytoolsKey" }, { "  Paste", "KeytoolsText" } },
      { { " " }, { "g", "KeytoolsKey" }, { "  \u{f07b} 2 keys", "KeytoolsGroup" } },
      { { " " }, { "h", "KeytoolsKey" }, { "  \u{f07b} Harpoon", "KeytoolsGroup" } },
    }, { shown.rows[3], shown.rows[4], shown.rows[5] })
  end)

  t.it("puts each key row's icon between key and text, faded with its row, and a blank where a row has none", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "a", desc = "Add", kind = "mapping", group = "most", icon = { "A", "KeytoolsIconAdd" } },
      { key = "b", desc = "Blame", kind = "mapping", group = "rarely", icon = { "B" } },
      { key = "c", desc = "Commit", kind = "mapping", group = "rarely" },
    }, { "<Space>" })

    t.eq({
      { { " " }, { "a", "KeytoolsKey" }, { "  A ", "KeytoolsIconAdd" }, { "Add", "KeytoolsText" } },
      {},
      { { " " }, { "── ", "KeytoolsRule" }, { "rarely used", "KeytoolsTitle" }, { " ──", "KeytoolsRule" } },
      { { " " }, { "b", "KeytoolsKey78" }, { "  B ", "KeytoolsText78" }, { "Blame", "KeytoolsText78" } },
      { { " " }, { "c", "KeytoolsKey78" }, { "    ", "KeytoolsText78" }, { "Commit", "KeytoolsText78" } },
    }, { unpack(shown.rows, 3, 7) })
  end)

  t.it(
    "splits the rows into most, rarely and never used, each later section after a blank row and a dashed title, its colours at 78% and 35%",
    function()
      local layout = make_sut()

      local shown = layout.of({
        { key = "a", desc = "Add", kind = "mapping", group = "most" },
        { key = "b", desc = "Blame", kind = "mapping", group = "rarely" },
        { key = "c", desc = "Commit", kind = "mapping", group = "never" },
        { key = "g", desc = "Git", kind = "group", group = "rarely" },
      }, { "<Space>" })

      t.eq({
        { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
        {},
        { { " " }, { "── ", "KeytoolsRule" }, { "rarely used", "KeytoolsTitle" }, { " ──", "KeytoolsRule" } },
        { { " " }, { "b", "KeytoolsKey78" }, { "  Blame", "KeytoolsText78" } },
        { { " " }, { "g", "KeytoolsKey78" }, { "  \u{f07b} Git", "KeytoolsGroup78" } },
        {},
        {
          { " " },
          { "── ", "KeytoolsRule" },
          { "not used yet", "KeytoolsTitle55" },
          { " ──", "KeytoolsRule" },
        },
        { { " " }, { "c", "KeytoolsKey35" }, { "  Commit", "KeytoolsText35" } },
      }, { unpack(shown.rows, 3, 10) })
    end
  )

  t.it("shows no title and full colour when every row falls in one section", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "a", desc = "Add", kind = "mapping", group = "never" },
      { key = "g", desc = "Git", kind = "group", group = "never" },
    }, { "<Space>" })

    t.eq({
      { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
      { { " " }, { "g", "KeytoolsKey" }, { "  \u{f07b} Git", "KeytoolsGroup" } },
      { { " " }, { ("─"):rep(37), "KeytoolsRule" } },
    }, { unpack(shown.rows, 3, 5) })
  end)

  t.it(
    "shows what each object would take two spaces after the longest description, as a count of lines when longer",
    function()
      local layout = make_sut()

      local shown = layout.of({
        { key = "p", desc = "paragraph", kind = "mapping", object = {}, taken = 6 },
        { key = "w", desc = "word", kind = "mapping", object = {}, taken = "harpoon" },
      }, { "y", "i" })

      t.eq({
        { { " " }, { "p", "KeytoolsKey" }, { "  paragraph", "KeytoolsText" }, { "  6 lines", "KeytoolsTaken" } },
        { { " " }, { "w", "KeytoolsKey" }, { "  word", "KeytoolsText" }, { "       harpoon", "KeytoolsTaken" } },
      }, { unpack(shown.rows, 3, 4) })
    end
  )

  t.it("puts the objects that would take nothing in a last section titled nothing here, at 35%", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = '"', desc = "quotes", kind = "mapping", object = {} },
      { key = "t", desc = "tag", kind = "mapping", object = {}, group = "rarely" },
      { key = "w", desc = "word", kind = "mapping", object = {}, taken = "harpoon" },
    }, { "y", "i" })

    t.eq({
      { { " " }, { "w", "KeytoolsKey" }, { "  word", "KeytoolsText" }, { "  harpoon", "KeytoolsTaken" } },
      {},
      { { " " }, { "── ", "KeytoolsRule" }, { "nothing here", "KeytoolsTitle55" }, { " ──", "KeytoolsRule" } },
      { { " " }, { '"', "KeytoolsKey35" }, { "  quotes", "KeytoolsText35" } },
      { { " " }, { "t", "KeytoolsKey35" }, { "  tag", "KeytoolsText35" } },
    }, { unpack(shown.rows, 3, 7) })
  end)

  t.it("cuts a description beside a take to 18 cells, so the take stays in view", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = '"', desc = "double quoted string without the quotes", kind = "mapping", object = {}, taken = "x" },
    }, { "y", "i" })

    t.eq({
      { " " },
      { '"', "KeytoolsKey" },
      { "  double quoted str…", "KeytoolsText" },
      { "  x", "KeytoolsTaken" },
    }, shown.rows[3])
  end)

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

  t.it("folds repeats into one row that shows its keys and leaves them out of the description", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "1", desc = "jump to file 1", kind = "mapping" },
      { key = "2", desc = "jump to file 2", kind = "mapping" },
      { key = "3", desc = "jump to file 3", kind = "mapping" },
      { key = "a", desc = "Add", kind = "mapping" },
    }, { "<Space>" })

    t.eq({
      { { "" }, { "1-3", "KeytoolsKey" }, { " jump to file", "KeytoolsText" } },
      { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
      { { " " }, { ("─"):rep(37), "KeytoolsRule" } },
    }, { unpack(shown.rows, 3, 5) })
  end)

  t.it("sizes the key column by keys of one or two cells, and starts a wider key in the padding", function()
    local layout = make_sut()
    local rows = { { key = "a", desc = "Add", kind = "mapping" } }
    for number = 1, 5 do
      rows[#rows + 1] = { key = tostring(number), desc = "jump to file " .. number, kind = "mapping" }
    end
    for _, key in ipairs({ ",", ".", ":", ";" }) do
      rows[#rows + 1] = { key = key, desc = "Toggle " .. key .. " at end-of-line", kind = "mapping" }
    end

    local shown = layout.of(rows, { "<Space>" })

    t.eq({
      { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
      { { "" }, { "1-5", "KeytoolsKey" }, { " jump to file", "KeytoolsText" } },
      { { "" }, { ",.:;", "KeytoolsKey" }, { " Toggle at end-of-line", "KeytoolsText" } },
    }, { unpack(shown.rows, 3, 5) })
  end)

  t.it("keeps the header and the legend in place and shows the rows that fit from the page asked for", function()
    local layout = require("pantry.keytools.core.popup.layout").new({
      cells = vim.fn.strdisplaywidth,
      label = require("pantry.keytools.core.popup.label").new(true),
      room = function()
        return 8
      end,
    })
    local rows = {}
    for index, key in ipairs({ "a", "b", "c", "d", "e", "f", "g", "h", "i", "j" }) do
      rows[index] = { key = key, desc = "Run " .. index, kind = "mapping" }
    end
    local keys_of = function(shown)
      return vim.tbl_map(function(row)
        return row[2][1]
      end, { unpack(shown.rows, 3, #shown.rows - 2) })
    end

    local second, past_the_end =
      layout.of(rows, { "<Space>" }, nil, { page = 1 }), layout.of(rows, {}, nil, { page = 9 })

    t.eq(
      { 8, { "c", "d", "e", "f" }, 1, { "⌃d/⌃u", "KeytoolsLegendKey" } },
      { #second.rows, keys_of(second), second.page, second.rows[8][11] }
    )
    t.eq({ { "g", "h", "i", "j" }, 3 }, { keys_of(past_the_end), past_the_end.page })
  end)

  t.it(
    "shows only the rows whose key or description holds the filter, ignoring case, and the filter in the trail",
    function()
      local layout = make_sut()

      local shown = layout.of({
        { key = "a", desc = "Add", kind = "mapping" },
        { key = "b", desc = "Branches", kind = "mapping" },
        { key = "D", desc = "Remove", kind = "mapping" },
      }, { "<Space>" }, nil, { filter = "d" })

      t.eq({
        { { " " }, { "<Space>", "KeytoolsKey" }, { " › ", "KeytoolsFaint" }, { "/d", "KeytoolsKey" } },
        { { " " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
        { { " " }, { "D", "KeytoolsKey" }, { "  Remove", "KeytoolsText" } },
      }, { shown.rows[1], shown.rows[3], shown.rows[4] })
    end
  )
end)

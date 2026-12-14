local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.popup.layout").new({
    cells = vim.fn.strdisplaywidth,
    label = function(key)
      return key
    end,
  })
end

t.describe("keytools popup layout view", function()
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

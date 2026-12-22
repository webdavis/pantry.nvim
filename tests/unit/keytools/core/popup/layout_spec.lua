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
      { { " " }, { "b", "KeytoolsKeyRarely" }, { "  B ", "KeytoolsTextRarely" }, { "Blame", "KeytoolsTextRarely" } },
      { { " " }, { "c", "KeytoolsKeyRarely" }, { "    ", "KeytoolsTextRarely" }, { "Commit", "KeytoolsTextRarely" } },
    }, { unpack(shown.rows, 3, 7) })
  end)
end)

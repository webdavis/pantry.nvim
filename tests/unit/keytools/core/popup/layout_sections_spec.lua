local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.popup.layout").new({
    cells = vim.fn.strdisplaywidth,
    label = function(key)
      return key
    end,
  })
end

t.describe("keytools popup layout sections", function()
  t.it(
    "splits the rows into most, rarely and never used, each later section after a blank row and a dashed title, its colours at 94% and 82%",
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
        { { " " }, { "b", "KeytoolsKeyRarely" }, { "  Blame", "KeytoolsTextRarely" } },
        { { " " }, { "g", "KeytoolsKeyRarely" }, { "  \u{f07b} Git", "KeytoolsGroupRarely" } },
        {},
        {
          { " " },
          { "── ", "KeytoolsRule" },
          { "not used yet", "KeytoolsTitleNever" },
          { " ──", "KeytoolsRule" },
        },
        { { " " }, { "c", "KeytoolsKeyNever" }, { "  Commit", "KeytoolsTextNever" } },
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
        { key = "p", desc = "paragraph", kind = "mapping", object = {}, value = 6 },
        { key = "w", desc = "word", kind = "mapping", object = {}, value = "harpoon" },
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
      { key = "w", desc = "word", kind = "mapping", object = {}, value = "harpoon" },
    }, { "y", "i" })

    t.eq({
      { { " " }, { "w", "KeytoolsKey" }, { "  word", "KeytoolsText" }, { "  harpoon", "KeytoolsTaken" } },
      {},
      {
        { " " },
        { "── ", "KeytoolsRule" },
        { "nothing here", "KeytoolsTitleNothing" },
        { " ──", "KeytoolsRule" },
      },
      { { " " }, { '"', "KeytoolsKeyNothing" }, { "  quotes", "KeytoolsTextNothing" } },
      { { " " }, { "t", "KeytoolsKeyNothing" }, { "  tag", "KeytoolsTextNothing" } },
    }, { unpack(shown.rows, 3, 7) })
  end)

  t.it("cuts a description beside a take to 18 cells, so the take stays in view", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = '"', desc = "double quoted string without the quotes", kind = "mapping", object = {}, value = "x" },
    }, { "y", "i" })

    t.eq({
      { " " },
      { '"', "KeytoolsKey" },
      { "  double quoted str…", "KeytoolsText" },
      { "  x", "KeytoolsTaken" },
    }, shown.rows[3])
  end)

  t.it("starts a value two cells after the key when no row has a description", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "a", kind = "mapping", value = "word" } }, { '"' })

    t.eq({ { " " }, { "a", "KeytoolsKey" }, { "  ", "KeytoolsText" }, { "word", "KeytoolsTaken" } }, shown.rows[3])
  end)
end)

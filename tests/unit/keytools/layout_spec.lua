local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.layout")
end

t.describe("keytools popup layout", function()
  t.it("starts with the keys pressed so far and the current group's name", function()
    local layout = make_sut()

    local shown = layout.of({}, { "<Space>", "g" }, "git")

    t.eq({
      { " " },
      { "<Space>", "KeytoolsKey" },
      { " › ", "KeytoolsFaint" },
      { "g", "KeytoolsKey" },
      { "   ", "KeytoolsFaint" },
      { "git", "KeytoolsGroup" },
    }, shown.rows[1])
  end)

  t.it("lists a row per key under a blank row, each key right-aligned to the widest key", function()
    local layout = make_sut()

    local shown = layout.of({
      { key = "<CR>", desc = "Run", kind = "mapping" },
      { key = "a", desc = "Add", kind = "mapping" },
    }, { "<Space>" })

    t.eq({
      {},
      { { " " }, { "<CR>", "KeytoolsKey" }, { "  Run", "KeytoolsText" } },
      { { "    " }, { "a", "KeytoolsKey" }, { "  Add", "KeytoolsText" } },
    }, { shown.rows[2], shown.rows[3], shown.rows[4] })
  end)

  t.it("leaves the owner out of the front of a description", function()
    local layout = make_sut()

    local shown = layout.of({ { key = "b", desc = "Snacks (Git): branches", kind = "mapping" } }, { "<Space>" })

    t.eq({ "  branches", "KeytoolsText" }, shown.rows[3][3])
  end)
end)

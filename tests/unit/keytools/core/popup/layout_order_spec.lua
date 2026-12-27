local t = require("test.testutil")
local popup = require("pantry.keytools.core.popup")

t.describe("keytools popup order", function()
  t.it("keeps folders and mappings in key order without usage headings when groups are off", function()
    local layout = popup.layout({ cells = vim.fn.strdisplaywidth, groups = false, symbols = false })
    local shown = layout.of({
      { key = "a", kind = "group", desc = "Actions", group = "never" },
      { key = "b", kind = "mapping", desc = "Blame", group = "rarely" },
      { key = "s", kind = "mapping", desc = "Status", group = "most" },
    }, { "g" })

    t.eq({
      { "a", "KeytoolsKeyNever" },
      { "b", "KeytoolsKeyRarely" },
      { "s", "KeytoolsKey" },
    }, { shown.rows[3][2], shown.rows[4][2], shown.rows[5][2] })
  end)
end)

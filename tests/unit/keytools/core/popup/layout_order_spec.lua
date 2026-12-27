local t = require("test.testutil")
local popup = require("pantry.keytools.core.popup")

t.describe("keytools popup order", function()
  t.it("keeps folders and mappings in key order without usage headings when groups are off", function()
    local layout = popup.layout({ cells = vim.fn.strdisplaywidth, groups = false, symbols = false })
    local shown = layout.of({
      { key = "a", kind = "group", desc = "Actions", group = "never", uses = 0 },
      { key = "b", kind = "mapping", desc = "Blame", group = "rarely", uses = 2 },
      { key = "s", kind = "mapping", desc = ("Status "):rep(10), group = "most", uses = 120 },
    }, { "g" })

    t.eq({
      { "a", "KeytoolsKey" },
      { "b", "KeytoolsKey" },
      { "s", "KeytoolsKey" },
    }, { shown.rows[3][2], shown.rows[4][2], shown.rows[5][2] })
    for i, count in ipairs({ "–", "2×", "120×" }) do
      local row = shown.rows[i + 2]
      local text = table.concat(vim.tbl_map(function(chunk)
        return chunk[1]
      end, row))
      t.eq(count, text:sub(-#count))
      t.eq(shown.width - 1, vim.fn.strdisplaywidth(text))
    end
  end)

  t.it("totals the uses of every key in a folded range", function()
    local layout = popup.layout({ cells = vim.fn.strdisplaywidth, groups = false, symbols = false })
    local shown = layout.of({
      { key = "1", kind = "mapping", desc = "file 1", uses = 4 },
      { key = "2", kind = "mapping", desc = "file 2", uses = 3 },
      { key = "3", kind = "mapping", desc = "file 3", uses = 2 },
    }, { "g" })

    local row = shown.rows[3]
    t.eq({ "1-3", "9×" }, { row[2][1], row[#row][1] })
  end)
end)

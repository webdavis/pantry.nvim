local t = require("test.testutil")

local sidebar = require("pantry.helptools.core.sidebar")

local sections = {
  { title = "Commands", tag = "oil.nvim-commands", line = 3, count = 1, groups = {} },
  {
    title = "Settings",
    tag = "oil.nvim-settings",
    line = 7,
    count = 4,
    groups = {
      { name = "float", line = 9, last = 10, count = 2 },
      { name = "view", line = 12, last = 13, count = 2 },
    },
  },
}
local pins = { { tag = "oil.nvim-settings", title = "Settings", plugin = "oil.nvim" } }

local texts = function(rows)
  return vim.tbl_map(function(row)
    return table.concat(vim.tbl_map(function(chunk)
      return chunk[1]
    end, row.chunks))
  end, rows)
end

t.describe("helptools sidebar", function()
  t.it("lists the pins, then the outline with the section and group that hold the line open", function()
    local rows = sidebar({ page = "oil.nvim", sections = sections, pins = pins, line = 10, width = 24 })

    t.eq({
      "oil.nvim",
      "",
      "── pins ──",
      "▌ Settings      oil.nvim",
      "",
      "── outline ──",
      "  ▸ Commands           1",
      "  ▾ Settings           4",
      "▌   ├╴float            2",
      "    └╴view             2",
    }, texts(rows))
  end)

  t.it("marks the section when the line sits outside its groups, and closes other sections", function()
    local rows = sidebar({ page = "oil.nvim", sections = sections, pins = {}, line = 4, width = 24 })

    t.eq({ "▌ ▾ Commands           1", "  ▸ Settings           4" }, vim.list_slice(texts(rows), 7, 8))
  end)

  t.it("gives each pin its tag and each outline row its line, to jump to", function()
    local rows = sidebar({ page = "oil.nvim", sections = sections, pins = pins, line = 10, width = 24 })

    t.eq({ "oil.nvim-settings", 3, 7, 9, 12 }, { rows[4].tag, rows[7].line, rows[8].line, rows[9].line, rows[10].line })
  end)

  t.it("says the page has no pins or headings rather than leaving a gap", function()
    local rows = texts(sidebar({ page = "p", sections = {}, pins = {}, line = 1, width = 20 }))

    t.eq({ "  no pins", "  no headings" }, { rows[4], rows[7] })
  end)

  t.it("cuts a name too long for the pane so its count still shows", function()
    local long = {
      {
        title = "Settings",
        tag = "s",
        line = 1,
        count = 3,
        groups = {
          { name = "adapter_to_scheme", line = 2, last = 3, count = 2 },
        },
      },
    }

    t.eq(
      "▌   └╴adapter_to_…  2",
      texts(sidebar({ page = "p", sections = long, pins = {}, line = 2, width = 21 }))[8]
    )
  end)

  t.it("puts the legend under a rule at the foot of the pane", function()
    local rows = texts(sidebar({
      page = "p",
      sections = {},
      pins = {},
      line = 1,
      width = 12,
      height = 10,
      legend = { { { "g?" }, { " all keys" } } },
    }))

    t.eq({ 10, ("─"):rep(12), "g? all keys" }, { #rows, rows[9], rows[10] })
  end)

  t.it("drops the groups farthest from the cursor's group so the legend stays in view", function()
    local rows = texts(sidebar({
      page = "oil.nvim",
      sections = sections,
      pins = pins,
      line = 12,
      width = 24,
      height = 11,
      legend = { { { "g? all keys" } } },
    }))

    t.eq({ 11, "▌   └╴view             2", "g? all keys" }, { #rows, rows[9], rows[11] })
  end)

  t.it("says what the page's cursor is on between the rule and the legend", function()
    local rows = texts(sidebar({
      page = "p",
      sections = {},
      pins = {},
      line = 1,
      width = 24,
      height = 12,
      at = { kind = "setting", name = "float.padding" },
      legend = { { { "g? all keys" } } },
    }))

    t.eq({ ("─"):rep(24), "setting  float.padding", "g? all keys" }, vim.list_slice(rows, 10, 12))
  end)
end)

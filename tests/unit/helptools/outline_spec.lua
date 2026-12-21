local t = require("test.testutil")

local outline = require("pantry.helptools.core.outline")

local heading = function(text, tag)
  return text .. (" "):rep(78 - #text - #tag) .. tag
end

local page = {
  "*oil.nvim.txt*  A file explorer",
  ("="):rep(78),
  heading("Commands", "*oil.nvim-commands*"),
  "",
  ":Oil",
  ("="):rep(78),
  heading("Settings", "*oil.nvim-settings*"),
  "",
  "float.border = 'rounded'",
  "float.padding = 2",
  "keymaps = {}",
  "view.sort = {}",
}

t.describe("helptools outline", function()
  t.it("lists a page's headings with their tag, line and number of entries", function()
    local sections = outline(page)

    t.eq(
      {
        { "Commands", "oil.nvim-commands", 3, 1 },
        { "Settings", "oil.nvim-settings", 7, 4 },
      },
      vim.tbl_map(function(s)
        return { s.title, s.tag, s.line, s.count }
      end, sections)
    )
  end)

  t.it("groups settings that share a prefix, leaving out a prefix used once", function()
    t.eq({ { name = "float", line = 9, last = 10, count = 2 } }, outline(page)[2].groups)
  end)

  t.it("says which section and group hold a line", function()
    local sections = outline(page)
    local section, group = outline.at(sections, 10)

    t.eq({ "Settings", "float" }, { section.title, group.name })
    t.eq({ "Settings" }, { outline.at(sections, 11).title })
    t.eq(nil, outline.at(sections, 1))
  end)

  t.it("counts aligned settings written under their parent, and groups them by that parent", function()
    local sections = outline({
      "*p.txt*",
      heading("Settings", "*p-settings*"),
      "keymaps     = {}",
      "",
      "float",
      '  float.border  = "rounded"',
      "  float.padding = 2",
      "open(dir, opts)",
      "toggle(…)",
    })

    t.eq({ 5, { { name = "float", line = 6, last = 7, count = 2 } } }, { sections[1].count, sections[1].groups })
  end)
end)

local t = require("test.testutil")

local search = require("pantry.helptools.core.search")

local PAGE = {
  file = "/help/doc/oil.nvim.txt",
  lines = {
    "*oil.nvim.txt*  A file explorer",
    "",
    "Options" .. (" "):rep(53) .. "*oil.nvim-options*",
    "",
    "Show hidden files with view_options.",
  },
}

t.describe("helptools search", function()
  t.it("gives each line holding the query with the tag of the section it is in", function()
    t.eq({
      {
        tag = "oil.nvim-options",
        plugin = "oil.nvim",
        file = "/help/doc/oil.nvim.txt",
        line = 5,
        text = "Show hidden files with view_options.",
      },
    }, search({ PAGE }, "hidden"))
  end)

  t.it("finds the query whatever its case", function()
    t.eq(
      { 5 },
      vim.tbl_map(function(row)
        return row.line
      end, search({ PAGE }, "HIDDEN"))
    )
  end)

  t.it("reads the query as plain text, not as a pattern", function()
    t.eq({ {}, {} }, { search({ PAGE }, "view.options"), search({ PAGE }, "%") })
  end)
end)

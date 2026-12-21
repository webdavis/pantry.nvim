local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools topics", function()
  require("tests.helpers.helptools_data")()

  t.it("lists the topics of every page helptools has built", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "topical")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# topical", "", "A plugin.", "", "## Usage", "", "Use it." }, dir .. "/README.md")
    local page = helptools.build("topical", dir)

    local usage = vim.iter(helptools.topics()):find(function(row)
      return row.tag == "topical-usage"
    end)

    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ plugin = "topical", section = "Usage", file = page }, {
      plugin = usage.plugin,
      section = usage.section,
      file = usage.file,
    })
  end)
end)

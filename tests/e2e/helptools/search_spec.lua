local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools search", function()
  require("tests.helpers.helptools_data")()

  t.it("searches every page helptools has built", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "findable")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# findable", "", "A plugin.", "", "## Usage", "", "Turn the widget on." }, dir .. "/README.md")
    local page = helptools.build("findable", dir)

    local rows = helptools.search("widget")

    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ { tag = "findable-usage", plugin = "findable", file = page, text = "Turn the widget on." } }, {
      { tag = rows[1].tag, plugin = rows[1].plugin, file = rows[1].file, text = rows[1].text },
    })
  end)
end)

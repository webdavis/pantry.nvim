local t = require("test.testutil")

local web = require("pantry.helptools.core.web")

local OIL = {
  repo = "https://github.com/stevearc/oil.nvim",
  issues = "https://github.com/stevearc/oil.nvim/issues",
  pulls = "https://github.com/stevearc/oil.nvim/pulls",
}

t.describe("helptools web", function()
  t.it("gives the repository, issues and pull requests of a GitHub https remote", function()
    t.eq(OIL, web("https://github.com/stevearc/oil.nvim.git"))
  end)
end)

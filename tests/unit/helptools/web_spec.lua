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

  t.it("reads a GitHub ssh remote in either of its forms", function()
    t.eq({ OIL, OIL }, {
      web("git@github.com:stevearc/oil.nvim.git"),
      web("ssh://git@github.com/stevearc/oil.nvim"),
    })
  end)

  t.it("gives no addresses without a GitHub remote", function()
    t.eq({}, { web("https://gitlab.com/someone/plugin.git"), web(nil) })
  end)
end)

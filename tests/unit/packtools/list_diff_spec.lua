local t = require("test.testutil")
local list_diff = require("pantry.packtools.core.list_diff")

local oil = { src = "https://github.com/stevearc/oil.nvim", when = "startup" }

t.describe("packtools list diff", function()
  t.it("names a plugin only in the saved list as added", function()
    t.eq({ { plugin = "oil.nvim", change = "added" } }, list_diff.diff({}, { oil }))
  end)

  t.it("names a plugin only in the running list as removed", function()
    t.eq({ { plugin = "oil.nvim", change = "removed" } }, list_diff.diff({ oil }, {}))
  end)
end)

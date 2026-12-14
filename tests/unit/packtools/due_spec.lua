local t = require("test.testutil")

local due = require("pantry.packtools.core.due")

local treesitter = { name = "nvim-treesitter", build = ":TSUpdate" }
local installed = { ["nvim-treesitter"] = { rev = "bbb", path = "/pack/nvim-treesitter" } }

t.describe("packtools builds due", function()
  t.it("gives a build that has not succeeded at the installed revision", function()
    t.eq(
      { { entry = treesitter, path = "/pack/nvim-treesitter" } },
      due({ treesitter }, installed, { ["nvim-treesitter"] = "aaa" })
    )
  end)

  t.it("skips a build already recorded at the installed revision", function()
    t.eq({}, due({ treesitter }, installed, { ["nvim-treesitter"] = "bbb" }))
  end)
end)

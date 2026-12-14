local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local pantry = { src = "webdavis/pantry.nvim", when = "startup" }
local oil = { src = "stevearc/oil.nvim", when = "startup" }

t.describe("packtools loading a plugin already on the path", function()
  t.it("leaves it out of what it adds to the pack", function()
    local loading, seen = make_sut({ ["pantry.nvim"] = true })

    loading.start({ pantry, oil })

    t.eq(
      { { "add", { "oil.nvim" } } },
      vim.tbl_filter(function(step)
        return step[1] == "add"
      end, seen.steps)
    )
  end)
end)

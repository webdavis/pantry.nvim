local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools local copy actions", function()
  t.it("remembers a local folder for a plugin and gives it in the row", function()
    local actions, _, state = make_sut({ locals = { flash = "/code/flash" } })

    local rows = actions.use_local("oil.nvim", "/code/oil")

    t.eq(
      { { { plugin = "oil.nvim", ["local"] = "/code/oil" } }, { flash = "/code/flash", ["oil.nvim"] = "/code/oil" } },
      {
        rows,
        state.locals,
      }
    )
  end)
end)

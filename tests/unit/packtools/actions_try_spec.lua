local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools try actions", function()
  t.it("clones a plugin for this Neovim, puts it on the path and remembers it", function()
    local actions, pack, state = make_sut({})

    local rows = actions.try("stevearc/oil.nvim")

    t.eq({
      { { plugin = "oil.nvim", path = "/try/oil.nvim", message = "loaded for this Neovim only", info = true } },
      { "/try/oil.nvim" },
      { ["oil.nvim"] = { src = "https://github.com/stevearc/oil.nvim" } },
    }, { rows, pack.on_path, state.tried })
  end)
end)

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

  t.it("keeps a tried plugin past the next start and gives the entry to paste", function()
    local actions, _, state = make_sut({ tried = { ["oil.nvim"] = { src = "https://github.com/stevearc/oil.nvim" } } })

    t.eq({
      { { plugin = "oil.nvim", entry = '{ src = "https://github.com/stevearc/oil.nvim" }' } },
      { ["oil.nvim"] = { src = "https://github.com/stevearc/oil.nvim", kept = true } },
    }, { actions.keep("oil.nvim"), state.tried })
  end)

  t.it("gives a problem row when asked to keep a plugin it did not try", function()
    t.eq({ { plugin = "oil.nvim", message = "was not tried" } }, make_sut({}).keep("oil.nvim"))
  end)
end)

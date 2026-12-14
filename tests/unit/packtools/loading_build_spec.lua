local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local named = function(seen, name)
  return vim.tbl_filter(function(step)
    return step[1] == name
  end, seen.steps)
end

t.describe("packtools loading builds", function()
  t.it("watches vim.pack's changes before adding the plugins when an entry has a build", function()
    local loading, seen = make_sut()

    loading.start({ { src = "linw1995/nvim-mcp", build = "make" } })

    t.eq({ { "changes.listen" }, { "add", { "nvim-mcp" } } }, { seen.steps[4], seen.steps[5] })
  end)

  t.it("watches nothing when no entry has a build", function()
    local loading, seen = make_sut()

    loading.start({ { src = "stevearc/oil.nvim" } })

    t.eq({}, named(seen, "changes.listen"))
  end)

  t.it("runs the build of a plugin vim.pack changed", function()
    local loading, seen = make_sut()
    loading.start({ { src = "linw1995/nvim-mcp", build = "make" } })

    seen.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "update" })

    t.eq({ { "build", { name = "nvim-mcp", path = "/pack/nvim-mcp" } } }, named(seen, "build"))
  end)

  t.it("loads a plugin before its Lua build runs", function()
    local loading, seen = make_sut()
    loading.start({ { src = "neovim-treesitter/nvim-treesitter", build = function() end } })

    seen.changed({ name = "nvim-treesitter", path = "/pack/nvim-treesitter", kind = "install" })

    t.eq({ { "packadd", "nvim-treesitter" } }, named(seen, "packadd"))
  end)

  t.it("records the folder of a build that succeeded", function()
    local loading, seen = make_sut()
    loading.start({ { src = "linw1995/nvim-mcp", build = "make" } })

    seen.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "install" })

    t.eq({ { "succeeded", "/pack/nvim-mcp" } }, named(seen, "succeeded"))
  end)
end)

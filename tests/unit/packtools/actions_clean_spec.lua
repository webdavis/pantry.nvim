local t = require("test.testutil")
local fakes = require("tests.helpers.packtools_actions")
local make_sut, oil = fakes.make_sut, fakes.oil

t.describe("packtools clean action", function()
  t.it("deletes only the plugins no longer in the list and gives their names", function()
    local actions, pack = make_sut({
      entries = { oil },
      installed = { oil = { rev = "aaa" }, old = { rev = "bbb" } },
    })

    local deleted = actions.clean()

    t.eq({ "del", { "old" } }, { pack.calls[2][1], pack.calls[2][2] })
    t.eq({ { plugin = "old" } }, deleted)
  end)

  t.it("deletes only the named plugin when given one", function()
    local actions, pack = make_sut({ installed = { old = { rev = "bbb" }, stale = { rev = "ccc" } } })

    local deleted = actions.clean("old")

    t.eq({ { "old" }, { { plugin = "old" } } }, { pack.calls[2][2], deleted })
  end)

  t.it("leaves out of clean a plugin that this Neovim has added", function()
    local actions, pack = make_sut({
      installed = { pantry = { rev = "aaa", active = true }, old = { rev = "bbb" } },
    })

    local deleted = actions.clean()

    t.eq({ { "old" }, { { plugin = "old" } } }, { pack.calls[2][2], deleted })
  end)

  t.it("gives the plugins deleted before vim.pack failed, then the failure as a row", function()
    local actions, pack = make_sut({ installed = { old = { rev = "bbb" } } })
    pack.fail = "boom"

    t.eq({ { plugin = "old" }, { plugin = "all plugins", message = "boom" } }, actions.clean())
  end)

  t.it("leaves vim.pack alone when no plugin is left to delete", function()
    local actions, pack = make_sut({ entries = { oil }, installed = { oil = { rev = "aaa" } } })

    t.eq({ {}, 1 }, { actions.clean(), #pack.calls })
  end)

  t.it("deletes nothing while the list has a problem, and says why", function()
    local actions, pack = make_sut({
      problems = { { plugin = "tokyonight.nvim", field = "src", message = "is missing" } },
      installed = { ["tokyonight.nvim"] = { rev = "aaa" } },
    })

    local cleaned = actions.clean()

    t.eq({ { { plugin = "all plugins", message = "the plugin list has problems, so nothing was cleaned" } }, 0 }, {
      cleaned,
      #vim.tbl_filter(function(call)
        return call[1] == "del"
      end, pack.calls),
    })
  end)
end)

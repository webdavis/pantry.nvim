local t = require("test.testutil")
local fakes = require("tests.helpers.packtools_actions")
local make_sut, oil = fakes.make_sut, fakes.oil

t.describe("packtools delete action", function()
  t.it("deletes only the plugins no longer in the list and gives their names", function()
    local actions, pack = make_sut({
      entries = { oil },
      installed = { oil = { rev = "aaa" }, old = { rev = "bbb" } },
    })

    local deleted = actions.delete()

    t.eq({ "del", { "old" } }, { pack.calls[2][1], pack.calls[2][2] })
    t.eq({ { plugin = "old" } }, deleted)
  end)

  t.it("leaves out of delete a plugin that this Neovim has added", function()
    local actions, pack = make_sut({
      installed = { pantry = { rev = "aaa", active = true }, old = { rev = "bbb" } },
    })

    local deleted = actions.delete()

    t.eq({ { "old" }, { { plugin = "old" } } }, { pack.calls[2][2], deleted })
  end)

  t.it("gives the plugins deleted before vim.pack failed, then the failure as a row", function()
    local actions, pack = make_sut({ installed = { old = { rev = "bbb" } } })
    pack.fail = "boom"

    t.eq({ { plugin = "old" }, { plugin = "all plugins", message = "boom" } }, actions.delete())
  end)

  t.it("leaves vim.pack alone when no plugin is left to delete", function()
    local actions, pack = make_sut({ entries = { oil }, installed = { oil = { rev = "aaa" } } })

    t.eq({ {}, 1 }, { actions.delete(), #pack.calls })
  end)
end)

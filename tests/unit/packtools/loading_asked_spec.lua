local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local event = { src = "tpope/vim-fugitive", when = { event = "User", pattern = "Never" } }

t.describe("packtools loading a plugin when asked", function()
  t.it("loads a listed plugin that has not loaded, and records why", function()
    local loading, seen = make_sut()
    loading.start({ event })

    loading.load("vim-fugitive")

    t.eq({ { "packadd", "vim-fugitive" }, "asked" }, {
      seen.steps[#seen.steps],
      loading.records.slowest()[1].why,
    })
  end)

  t.it("names a plugin that is not in the list in a problem notice", function()
    local loading, seen = make_sut()
    loading.start({ event })

    loading.load("vim-fugitiv")

    t.eq(
      { "problem", { plugin = "vim-fugitiv", field = "load", message = "is not in the plugin list" } },
      seen.steps[#seen.steps]
    )
  end)

  t.it("names a plugin as not in the list once it has stopped", function()
    local loading, seen = make_sut()
    loading.start({ event })
    loading.stop()

    loading.load("vim-fugitive")

    t.eq(
      { "problem", { plugin = "vim-fugitive", field = "load", message = "is not in the plugin list" } },
      seen.steps[#seen.steps]
    )
  end)
end)

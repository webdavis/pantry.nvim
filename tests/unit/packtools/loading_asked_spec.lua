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
end)

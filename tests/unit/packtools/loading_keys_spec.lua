local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local never = { event = "User", pattern = "Never" }

local yanky = function(keys)
  return { src = "gbprod/yanky.nvim", when = never, keys = keys }
end

t.describe("packtools loading on a key", function()
  t.it("maps each key once at start, with its options and text run as keys", function()
    local loading, seen = make_sut()

    loading.start({ yanky({ { "p", "<Plug>(YankyPutAfter)", mode = { "n", "x" }, desc = "Put after" } }) })

    local mapping = vim.deepcopy(seen.mapped)
    mapping[1].callback = nil
    t.eq({
      {
        mode = { "n", "x" },
        lhs = "p",
        opts = { desc = "Put after", expr = true, remap = true },
      },
    }, mapping)
  end)

  t.it("gives the load to run after the key's expression, before the pending count and the text", function()
    local loading, seen = make_sut()
    loading.start({ yanky({ { "p", "<Plug>(YankyPutAfter)" } }) })

    local keys = seen.mapped[1].callback()

    t.eq({ '<run yanky.nvim>"a3<Plug>(YankyPutAfter)', 0 }, { keys, #loading.records.slowest() })
  end)

  t.it("loads the plugin for the key when the load it gave runs", function()
    local loading, seen = make_sut()
    loading.start({ yanky({ { "p", "<Plug>(YankyPutAfter)" } }) })
    seen.mapped[1].callback()

    seen.deferred()

    t.eq({ { "packadd", "yanky.nvim" }, "key" }, { seen.steps[#seen.steps], loading.records.slowest()[1].why })
  end)

  t.it("gives the text alone once the plugin has loaded", function()
    local loading, seen = make_sut()
    loading.start({ yanky({ { "p", "<Plug>(YankyPutAfter)" } }) })
    loading.load("yanky.nvim")

    t.eq("<Plug>(YankyPutAfter)", seen.mapped[1].callback())
  end)

  t.it("calls a function key after loading and gives what it returns", function()
    local loading, seen = make_sut()
    local order = {}
    loading.start({
      yanky({
        {
          "<leader>p",
          function()
            order[#order + 1] = seen.steps[#seen.steps][1]
            return "<Ignore>"
          end,
          expr = true,
        },
      }),
    })

    local keys = seen.mapped[1].callback()

    t.eq({ "<Ignore>", { "packadd" } }, { keys, order })
  end)

  t.it("removes each key's mapping when it stops", function()
    local loading, seen = make_sut()
    loading.start({ yanky({ { "p", "<Plug>(YankyPutAfter)" } }) })

    loading.stop()

    t.eq({ "unmap", seen.mapped[1] }, seen.steps[#seen.steps])
  end)
end)

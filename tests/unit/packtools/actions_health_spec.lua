local t = require("test.testutil")
local fakes = require("tests.helpers.packtools_actions")
local make_sut, oil = fakes.make_sut, fakes.oil

t.describe("packtools health action", function()
  t.it("gives the list's problems, the plugins not installed and those no longer listed as health", function()
    local problem = { plugin = "bad", field = "wake", message = "wake must be true or false" }
    local actions = make_sut({
      entries = { oil },
      problems = { problem },
      installed = { old = { rev = "bbb" } },
    })

    t.eq({
      problem,
      { plugin = "oil", field = "install", message = "is not installed" },
      { plugin = "old", field = "list", message = "is installed but no longer in the list" },
    }, actions.health())
  end)

  t.it("flags nothing for a plugin added outside the list", function()
    local actions = make_sut({ installed = { ["pantry.nvim"] = { rev = "aaa", lock = "aaa", active = true } } })

    t.eq({}, actions.health())
  end)

  t.it("flags a local entry whose folder does not exist as health", function()
    local actions = make_sut({
      entries = { { name = "mine", dir = "/code/mine" }, { name = "gone", dir = "/code/gone" } },
      folders = { "/code/mine" },
    })

    t.eq({ { plugin = "gone", field = "dir", message = "/code/gone does not exist" } }, actions.health())
  end)

  t.it("flags a plugin whose revision on disk differs from the lock file as health", function()
    local actions = make_sut({ entries = { oil }, installed = { oil = { rev = "ddd", lock = "aaa" } } })

    t.eq({ { plugin = "oil", field = "lock", message = "is at ddd, but the lock file says aaa" } }, actions.health())
  end)

  t.it("says in health when vim.pack cannot tell a plugin's revision on disk", function()
    local actions = make_sut({ entries = { oil }, installed = { oil = { lock = "aaa" } } })

    t.eq(
      { { plugin = "oil", field = "lock", message = "cannot be checked, as no revision on disk is known" } },
      actions.health()
    )
  end)

  t.it("asks git for the revisions on disk once per health check", function()
    local actions, pack = make_sut({ entries = { oil }, installed = { oil = { rev = "aaa", lock = "aaa" } } })

    actions.health()

    t.eq(1, pack.heads)
  end)

  t.it("flags a plugin whose lock file address differs from the list's", function()
    local actions = make_sut({
      entries = { oil },
      installed = { oil = { rev = "aaa", lock = "aaa" } },
      lock = { oil = "https://github.com/someone/oil.nvim" },
    })

    t.eq({
      {
        plugin = "oil",
        field = "src",
        message = "installs from https://github.com/someone/oil.nvim, as the lock file says",
      },
    }, actions.health())
  end)

  t.it("lists a held plugin with its reason as information, not as a problem", function()
    local held = vim.tbl_extend("force", oil, { version = "abc1234", hold = "until the fix ships" })
    local actions = make_sut({ entries = { held }, installed = { oil = { rev = "abc1234", lock = "abc1234" } } })

    t.eq({
      { plugin = "oil", field = "hold", message = "is held at abc1234: until the fix ships", info = true },
    }, actions.health())
  end)
end)

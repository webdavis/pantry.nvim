local t = require("test.testutil")
local fakes = require("tests.helpers.packtools_actions")
local make_sut, oil = fakes.make_sut, fakes.oil

t.describe("packtools actions that read", function()
  t.it("lists an installed plugin with its state, revision, source, when it loads and whether it loaded", function()
    local actions = make_sut({
      entries = { oil },
      installed = { oil = { rev = "abc1234", src = oil.src, active = true } },
      records = { { plugin = "oil", at = 1, took = 2, why = "startup" } },
    })

    t.eq({
      { name = "oil", state = "installed", version = "abc1234", source = oil.src, when = "startup", loaded = true },
    }, actions.list())
  end)

  t.it("lists a plugin that this Neovim added outside the list as outside", function()
    local actions = make_sut({
      installed = {
        ["pantry.nvim"] = { rev = "abc1234", src = "https://github.com/webdavis/pantry.nvim", active = true },
      },
    })

    t.eq({
      {
        name = "pantry.nvim",
        state = "outside",
        version = "abc1234",
        source = "https://github.com/webdavis/pantry.nvim",
        loaded = false,
      },
    }, actions.list())
  end)

  t.it("lists a local folder, a plugin not installed yet and one installed but no longer listed", function()
    local actions = make_sut({
      entries = {
        { name = "mine", dir = "/code/mine", when = "late" },
        { name = "flash", src = "https://github.com/folke/flash.nvim", version = "v2", when = "late" },
      },
      installed = { old = { rev = "def5678", src = "https://github.com/x/old.nvim" } },
    })

    t.eq({
      { name = "mine", state = "local", source = "/code/mine", when = "late", loaded = false },
      {
        name = "flash",
        state = "missing",
        version = "v2",
        source = "https://github.com/folke/flash.nvim",
        when = "late",
        loaded = false,
      },
      {
        name = "old",
        state = "unlisted",
        version = "def5678",
        source = "https://github.com/x/old.nvim",
        loaded = false,
      },
    }, actions.list())
  end)

  t.it("writes an event plugin's when as its events and patterns", function()
    local actions = make_sut({
      entries = {
        { name = "mine", dir = "/code/mine", when = { event = { "BufRead", "BufNewFile" }, pattern = "*.md" } },
      },
    })

    t.eq("BufRead,BufNewFile *.md", actions.list()[1].when)
  end)

  t.it("reads the revision on disk from each plugin's folder, not the lock file's from vim.pack", function()
    local actions = make_sut({ entries = { oil }, installed = { oil = { rev = "ddd", lock = "aaa" } } })

    t.eq("ddd", actions.list()[1].version)
  end)

  t.it("lists why a plugin is held at its version", function()
    local held = vim.tbl_extend("force", oil, { version = "abc1234", hold = "until the fix ships" })
    local actions = make_sut({ entries = { held } })

    t.eq("until the fix ships", actions.list()[1].hold)
  end)

  t.it("gives the load times slowest first in milliseconds", function()
    local actions = make_sut({
      records = {
        { plugin = "quick", at = 1, took = 500000, why = "startup" },
        { plugin = "slow", at = 2, took = 12000000, why = "late" },
      },
    })

    t.eq(
      { { plugin = "slow", ms = 12, why = "late" }, { plugin = "quick", ms = 0.5, why = "startup" } },
      actions.times()
    )
  end)

  t.it("gives the update log's lines", function()
    local actions = make_sut({ log = { "# Update 2026-12-14", "oil: aaa -> ccc" } })

    t.eq({ "# Update 2026-12-14", "oil: aaa -> ccc" }, actions.log())
  end)

  t.it("asks git for the revisions on disk once per list", function()
    local actions, pack = make_sut({ entries = { oil }, installed = { oil = { rev = "aaa" }, old = { rev = "bbb" } } })

    actions.list()

    t.eq(1, pack.heads)
  end)

  t.it("lists a plugin whose folder was deleted as missing", function()
    local actions = make_sut({ entries = { oil }, installed = { oil = { lock = "aaa", deleted = true } } })

    t.eq("missing", actions.list()[1].state)
  end)
end)

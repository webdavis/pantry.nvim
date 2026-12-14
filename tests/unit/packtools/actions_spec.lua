local t = require("test.testutil")

local fake_pack = function(installed)
  local pack = { calls = {}, after = {} }
  pack.get = function(names, opts)
    pack.calls[#pack.calls + 1] = { "get", names, opts }
    local found = {}
    for name, plugin in vim.spairs(installed) do
      found[#found + 1] = {
        active = plugin.active or false,
        path = "/pack/" .. name,
        rev = opts.info == false and plugin.lock or plugin.rev,
        spec = { name = name, src = plugin.src },
      }
    end
    return found
  end
  pack.update = function(names, opts)
    pack.calls[#pack.calls + 1] = { "update", names, opts }
    for name, rev in pairs(pack.after) do
      installed[name].rev = rev
    end
    if pack.fail then
      error(pack.fail, 0)
    end
  end
  pack.del = function(names, opts)
    pack.calls[#pack.calls + 1] = { "del", names, opts }
    for _, name in ipairs(names) do
      installed[name] = nil
    end
    if pack.fail then
      error(pack.fail, 0)
    end
  end
  return pack
end

local make_sut = function(given)
  given = given or {}
  local records = require("pantry.packtools.core.records").new()
  for _, record in ipairs(given.records or {}) do
    records.add(record)
  end
  local pack = fake_pack(given.installed or {})
  local actions = require("pantry.packtools.core.actions").new({
    pack = pack,
    records = records,
    entries = function()
      return given.entries or {}
    end,
    problems = function()
      return given.problems or {}
    end,
    log = function()
      return given.log or {}
    end,
    exists = function(path)
      return vim.tbl_contains(given.folders or {}, path)
    end,
  })
  return actions, pack
end

local oil = { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "v2", when = "startup" }

t.describe("packtools actions", function()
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

  t.it("reads the revisions on disk from vim.pack without asking the network", function()
    local actions, pack = make_sut()

    actions.list()

    t.eq({ "get", nil, { info = true, offline = true } }, pack.calls[1])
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

  t.it("updates the named plugins at once and gives each revision that changed", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" } },
    })
    pack.after = { oil = "ccc" }

    local changed = actions.update({ "oil", "flash" })

    t.eq({ "update", { "oil", "flash" }, { force = true } }, pack.calls[2])
    t.eq({ { plugin = "oil", from = "aaa", to = "ccc" } }, changed)
  end)

  t.it("gives a plugin vim.pack failed to update as a row with its message", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" } },
    })
    pack.after = { oil = "ccc" }
    pack.fail = "vim.pack:\n\n`flash`:\nv9 is not a branch, tag or commit"

    local changed = actions.update({ "oil", "flash" })

    t.eq({
      { plugin = "oil", from = "aaa", to = "ccc" },
      { plugin = "flash", message = "v9 is not a branch, tag or commit" },
    }, changed)
  end)

  t.it("restores every plugin to the revision in the lock file without asking the network", function()
    local actions, pack = make_sut({ installed = { oil = { rev = "ccc" } } })
    pack.after = { oil = "aaa" }

    local changed = actions.restore()

    t.eq({ "update", nil, { force = true, offline = true, target = "lockfile" } }, pack.calls[2])
    t.eq({ { plugin = "oil", from = "ccc", to = "aaa" } }, changed)
  end)

  t.it("gives a restore failure that names no plugin as a row for all plugins with its message", function()
    local actions, pack = make_sut({ installed = { oil = { rev = "ccc" } } })
    pack.fail = "No `git` executable"

    t.eq({ { plugin = "all plugins", message = "No `git` executable" } }, actions.restore())
  end)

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

  t.it("gives the update log's lines", function()
    local actions = make_sut({ log = { "# Update 2026-12-14", "oil: aaa -> ccc" } })

    t.eq({ "# Update 2026-12-14", "oil: aaa -> ccc" }, actions.log())
  end)
end)

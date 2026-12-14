local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools update and restore actions", function()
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

  t.it("fetches only the plugins the offline restore left off their lock revision, then restores them", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa", lock = "aaa" }, flash = { rev = "bbb", lock = "ddd" } },
    })
    local calls = {}
    pack.update = function(names, opts)
      calls[#calls + 1] = { names, opts }
    end

    actions.restore()

    t.eq({
      { nil, { force = true, offline = true, target = "lockfile" } },
      { { "flash" }, { force = true, target = "lockfile" } },
    }, calls)
  end)

  t.it("gives a row for a plugin still off its lock revision after the fetch", function()
    local actions, pack = make_sut({ installed = { flash = { rev = "bbb", lock = "ddd" } } })
    pack.update = function() end

    t.eq({ { plugin = "flash", message = "is at bbb, but the lock file says ddd" } }, actions.restore())
  end)

  t.it("gives a restore failure that names no plugin as a row for all plugins with its message", function()
    local actions, pack = make_sut({ installed = { oil = { rev = "ccc" } } })
    pack.fail = "No `git` executable"

    t.eq({ { plugin = "all plugins", message = "No `git` executable" } }, actions.restore())
  end)
end)

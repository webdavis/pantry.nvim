local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

local day = 86400
local now = 100 * day

local waiting = function()
  return make_sut({
    installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" } },
    wait_days = 3,
    now = now,
    commits = {
      oil = { { rev = "ccc", date = now - day }, { rev = "ddd", date = now - 5 * day } },
      flash = { { rev = "eee", date = now - day } },
    },
  })
end

t.describe("packtools update with wait days", function()
  t.it("moves each plugin to its newest commit old enough and leaves one with only young commits", function()
    local actions, pack = waiting()

    local rows = actions.update()

    t.eq({ { "oil", "ddd" } }, pack.reverts)
    t.eq({
      { plugin = "oil", from = "aaa", to = "ddd", restart = true },
      { plugin = "flash", message = "1 new commit, the first qualifies in 2 days" },
    }, rows)
  end)

  t.it("refuses to change plugins again until Neovim restarts after it moved one", function()
    local actions = waiting()
    actions.update()

    t.eq({ { plugin = "oil", message = "restart Neovim to finish updating oil" } }, actions.update())
  end)

  t.it("updates a plugin on a version range or tag without waiting and says so", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" } },
      wait_days = 3,
      now = now,
      commits = { oil = false },
    })
    pack.after = { oil = "zzz" }

    local rows = actions.update()

    t.eq({ "update", { "oil" }, { force = true } }, pack.calls[2])
    t.eq({
      { plugin = "oil", from = "aaa", to = "zzz" },
      { plugin = "oil", message = "updated without waiting: version ranges and tags don't wait", info = true },
    }, rows)
  end)

  t.it("lets plugins change again after an update that moved none by waiting", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" } },
      wait_days = 3,
      now = now,
      commits = { oil = false },
    })
    pack.after = { oil = "zzz" }
    actions.update()
    pack.after = { oil = "yyy" }

    t.eq({ plugin = "oil", from = "zzz", to = "yyy" }, actions.update()[1])
  end)
end)

t.describe("packtools update with wait days and a failed fetch", function()
  t.it("leaves a plugin whose new commits could not be read and says why", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" } },
      wait_days = 3,
      now = now,
      commits = { oil = "could not fetch: gone" },
    })

    t.eq({ { { plugin = "oil", message = "could not fetch: gone" } }, {} }, { actions.update(), pack.reverts })
  end)
end)

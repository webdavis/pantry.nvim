local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools pending action", function()
  t.it("gives what an update would bring per plugin, flags breaking ones and changes nothing", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" }, mini = { rev = "ccc" } },
      commits = {
        oil = {
          { rev = "c2", subject = "feat!: drop setup()", body = "" },
          { rev = "c1", subject = "fix: x", body = "" },
        },
        flash = { { rev = "f1", subject = "fix: y", body = "" } },
        mini = {},
      },
    })

    local rows = actions.pending()

    t.eq({
      { plugin = "flash", commits = 1, log = { { rev = "f1", subject = "fix: y" } } },
      {
        plugin = "oil",
        commits = 2,
        log = { { rev = "c2", subject = "feat!: drop setup()" }, { rev = "c1", subject = "fix: x" } },
        breaking = true,
        breaking_commits = { { rev = "c2", subject = "feat!: drop setup()" } },
      },
    }, rows)
    t.eq({}, pack.reverts)
    t.eq(nil, pack.calls[1])
  end)

  t.it("says a plugin on a version range or tag has no new commits it can show", function()
    local actions = make_sut({ installed = { oil = { rev = "aaa" } }, commits = { oil = false } })

    t.eq({
      { plugin = "oil", message = "version ranges and tags show no new commits", info = true },
    }, actions.pending())
  end)
end)

t.describe("packtools pending log", function()
  t.it("gives each pending plugin its new commits, newest first, with their subjects", function()
    local actions = make_sut({
      installed = { oil = { rev = "aaa" } },
      commits = {
        oil = { { rev = "c2", subject = "fix: b", body = "" }, { rev = "c1", subject = "feat: a", body = "" } },
      },
    })

    t.eq({ { rev = "c2", subject = "fix: b" }, { rev = "c1", subject = "feat: a" } }, actions.pending()[1].log)
  end)
end)

t.describe("packtools pending failures", function()
  t.it("says when a plugin's new commits could not be read, so it never looks up to date", function()
    local actions = make_sut({ installed = { oil = { rev = "aaa" } }, commits = { oil = "could not fetch: gone" } })

    t.eq({ { plugin = "oil", message = "could not fetch: gone", failed = true } }, actions.pending())
  end)
end)

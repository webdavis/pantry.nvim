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
      { plugin = "flash", commits = 1 },
      {
        plugin = "oil",
        commits = 2,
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

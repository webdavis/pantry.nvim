local t = require("test.testutil")
local git = require("pantry.foyer.git")
local eq = t.eq

t.describe("foyer git", function()
  t.it("the last commit is read as its time and its subject", function()
    eq({ time = 1700000000, subject = "Merge pull request #171" }, git.commit("1700000000\0Merge pull request #171\n"))
    eq(nil, git.commit(nil))
  end)

  t.it("git is asked without taking optional locks, so a background question never holds the index lock", function()
    local argv = git.argv("/repo", git.status)

    eq({ "git", "--no-optional-locks", "-C", "/repo" }, vim.list_slice(argv, 12, 15))
  end)

  t.it("the ignored files are read from check-ignore, and a failure tells nothing", function()
    eq(
      { ["/repo/a.log"] = true, ["/repo/b.log"] = true },
      git.ignored({ code = 0, stdout = "/repo/a.log\0/repo/b.log\0" })
    )
    eq({}, git.ignored({ code = 1, stdout = "" }))
    eq(nil, git.ignored({ code = 128, stdout = "" }))
  end)
end)

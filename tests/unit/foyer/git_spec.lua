local t = require("test.testutil")
local eq = t.eq

t.describe("foyer git", function()
  local CLEAN = {
    "env",
    "-u",
    "GIT_DIR",
    "-u",
    "GIT_WORK_TREE",
    "-u",
    "GIT_INDEX_FILE",
    "-u",
    "GIT_OBJECT_DIRECTORY",
    "-u",
    "GIT_COMMON_DIR",
    "git",
    "-C",
    "/repo",
  }

  t.it(
    "git is asked for a nul-separated status, every untracked file listed, without the environment a hook exports",
    function()
      local git = require("pantry.foyer.git")
      eq(
        vim.list_extend(vim.deepcopy(CLEAN), { "status", "--porcelain", "-z", "--branch", "--untracked-files=all" }),
        git.argv("/repo", git.status)
      )
    end
  )

  t.it("every question to git leaves out the environment a hook exports", function()
    eq(
      vim.list_extend(vim.deepcopy(CLEAN), { "log", "-1" }),
      require("pantry.foyer.git").argv("/repo", { "log", "-1" })
    )
  end)

  t.it("the last commit is read as its time and its subject", function()
    local git = require("pantry.foyer.git")
    eq({ "log", "-1", "--format=%ct%x00%s" }, git.log)
    eq({ time = 1700000000, subject = "Merge pull request #171" }, git.commit("1700000000\0Merge pull request #171\n"))
    eq(nil, git.commit(nil))
  end)

  t.it("the ignored files are read from check-ignore, and a failure tells nothing", function()
    local git = require("pantry.foyer.git")
    eq({ "check-ignore", "--stdin", "-z" }, git.ignore)
    eq(
      { ["/repo/a.log"] = true, ["/repo/b.log"] = true },
      git.ignored({ code = 0, stdout = "/repo/a.log\0/repo/b.log\0" })
    )
    eq({}, git.ignored({ code = 1, stdout = "" }))
    eq(nil, git.ignored({ code = 128, stdout = "" }))
  end)
end)

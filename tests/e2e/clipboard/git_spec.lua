local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Folder = require("tests.folder")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

local git = function(dir, ...)
  local cmd = { "git", "-C", dir, "-c", "core.hooksPath=/dev/null", "-c", "core.fsmonitor=false" }
  local result = vim.system(vim.list_extend(cmd, { ... })):wait(1000)
  assert(result.code == 0, result.stderr)
end

t.describe("clipboard GitHub links", function()
  Helpers.new_child()

  t.it("does not link to a staged file that is absent from HEAD", function()
    local dir = Folder.make({ "new.txt" })
    git(dir, "init", "-q")
    git(
      dir,
      "-c",
      "user.name=Tester",
      "-c",
      "user.email=test@example.com",
      "-c",
      "commit.gpgSign=false",
      "commit",
      "-qm",
      "Empty",
      "--allow-empty"
    )
    git(dir, "remote", "add", "origin", "git@github.com:owner/repo.git")
    git(dir, "add", "new.txt")
    n.command("edit " .. vim.fn.fnameescape(dir .. "/new.txt"))
    c.setup()

    n.exec_lua([[require("pantry.clipboard").copy("github_link")]])

    eq("Nothing to copy: the file is not in this commit", c.notices()[1].message)
  end)
end)

local t = require("test.testutil")
local changed = require("pantry.foyer.changed")
local eq = t.eq

t.describe("foyer changed", function()
  local status = function(...)
    return table.concat({ ... }, "\0") .. "\0"
  end
  local branch = status("# branch.oid 4dd910b2c3", "# branch.head main")

  t.it("an untracked file keeps its whole name, spaces and accents too", function()
    eq({ { path = "/repo/my notes/café.txt", status = "?" } }, changed.files(status("? my notes/café.txt"), "/repo"))
  end)

  t.it("a renamed file reports the name it now has", function()
    local renamed = status("2 R. N... 100644 100644 100644 1a 1a R100 renamed file.txt", "committed.txt")

    eq({ { path = "/repo/renamed file.txt", status = "R" } }, changed.files(renamed, "/repo"))
  end)

  t.it("the branch lines are not files", function()
    local output = branch .. status("1 .M N... 100644 100644 100644 1a 1a committed.txt")

    eq({ { path = "/repo/committed.txt", status = "M" } }, changed.files(output, "/repo"))
  end)

  t.it("each file has git's own status letter, the staged one first", function()
    local output = status(
      "1 M. N... 100644 100644 100644 1a 1b staged.txt",
      "1 .M N... 100644 100644 100644 1a 1a modified.txt",
      "1 AM N... 000000 100644 100644 00 1b both.txt",
      "1 .D N... 100644 100644 000000 1a 1a deleted.txt",
      "u UU N... 100644 100644 100644 100644 1a 1b 1c conflict.txt"
    )

    local letters = vim.tbl_map(function(file)
      return file.status
    end, changed.files(output, "/repo"))

    eq({ "M", "M", "A", "D", "U" }, letters)
  end)

  t.it("outside a repository there are no changed files and no branch", function()
    eq({ {}, nil }, { changed.files(nil, "/folder"), changed.branch(nil) })
  end)

  t.it("the branch names the commits ahead of and behind its remote, when there are any", function()
    eq("main ↑2 ↓3", changed.branch(branch .. status("# branch.upstream origin/main", "# branch.ab +2 -3")))
    eq("main ↓1", changed.branch(branch .. status("# branch.upstream origin/main", "# branch.ab +0 -1")))
    eq("main", changed.branch(branch .. status("# branch.upstream origin/main", "# branch.ab +0 -0")))
    eq("main", changed.branch(branch))
  end)

  t.it("a detached HEAD is named by its short commit", function()
    eq("detached at 4dd910b", changed.branch(status("# branch.oid 4dd910b2c3e1", "# branch.head (detached)")))
  end)

  t.it("a repository with no commit yet says so after its branch", function()
    eq("main (no commits)", changed.branch(status("# branch.oid (initial)", "# branch.head main")))
  end)
end)

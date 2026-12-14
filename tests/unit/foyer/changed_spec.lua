local t = require("test.testutil")
local changed = require("pantry.foyer.changed")
local eq = t.eq

t.describe("foyer changed", function()
  t.it("an untracked file keeps its whole name, spaces and accents too", function()
    eq({ { path = "/repo/my notes/café.txt", status = "?" } }, changed.files("?? my notes/café.txt\0", "/repo"))
  end)

  t.it("a renamed file reports the name it now has", function()
    eq({ { path = "/repo/renamed.txt", status = "R" } }, changed.files("R  renamed.txt\0committed.txt\0", "/repo"))
  end)

  t.it("the branch line is not a file", function()
    eq({ { path = "/repo/committed.txt", status = "M" } }, changed.files("## main\0 M committed.txt\0", "/repo"))
  end)

  t.it("each file has git's own status letter, the staged one first", function()
    local status = "M  staged.txt\0 M modified.txt\0AM both.txt\0 D deleted.txt\0D  removed.txt\0A  added.txt\0"

    local letters = vim.tbl_map(function(file)
      return file.status
    end, changed.files(status, "/repo"))

    eq({ "M", "M", "A", "D", "D", "A" }, letters)
  end)

  t.it("outside a repository there are no changed files and no branch", function()
    eq({ {}, nil }, { changed.files(nil, "/folder"), changed.branch(nil) })
  end)

  t.it("the branch names the commits ahead of and behind its remote, when there are any", function()
    eq("main ↑2 ↓3", changed.branch("## main...origin/main [ahead 2, behind 3]\0"))
    eq("main ↓1", changed.branch("## main...origin/main [behind 1]\0"))
    eq("main", changed.branch("## main...origin/main\0 M one.lua\0"))
    eq("feat/foyer", changed.branch("## feat/foyer\0?? fresh.txt\0"))
    eq("main", changed.branch("## main...origin/main [gone]\0"))
  end)
end)

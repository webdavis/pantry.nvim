local t = require("test.testutil")
local eq = t.eq

t.describe("foyer changed", function()
  t.it("an untracked file keeps its whole name, spaces and accents too", function()
    local files = require("pantry.foyer.changed").files("?? my notes/café.txt\0", "/repo")
    eq({ { path = "/repo/my notes/café.txt", status = "??", word = "new" } }, files)
  end)

  t.it("an unstaged change reports its whole path", function()
    local files = require("pantry.foyer.changed").files(" M committed.txt\0", "/repo")
    eq({ { path = "/repo/committed.txt", status = "M", word = "modified" } }, files)
  end)

  t.it("a renamed file reports the name it now has", function()
    local files = require("pantry.foyer.changed").files("R  renamed.txt\0committed.txt\0", "/repo")
    eq({ { path = "/repo/renamed.txt", status = "R", word = "renamed" } }, files)
  end)

  t.it("the branch line is not a file", function()
    local files = require("pantry.foyer.changed").files("## main\0 M committed.txt\0", "/repo")
    eq({ { path = "/repo/committed.txt", status = "M", word = "modified" } }, files)
  end)

  t.it("each file says its status in words", function()
    local status = "M  staged.txt\0 M modified.txt\0MM both.txt\0 D deleted.txt\0D  removed.txt\0A  added.txt\0"
    local words = vim.tbl_map(function(file)
      return file.word
    end, require("pantry.foyer.changed").files(status, "/repo"))
    eq({ "staged", "modified", "modified", "deleted", "deleted", "new" }, words)
  end)

  t.it("outside a repository there are no changed files", function()
    eq({}, require("pantry.foyer.changed").files(nil, "/folder"))
  end)

  t.it("the branch is read from the branch line", function()
    eq("main", require("pantry.foyer.changed").branch("## main...origin/main [ahead 1]\0 M committed.txt\0"))
  end)

  t.it("a branch that follows no remote is read too", function()
    eq("feat/foyer", require("pantry.foyer.changed").branch("## feat/foyer\0?? fresh.txt\0"))
  end)

  t.it("a repository with no commit yet still names its branch", function()
    eq("main", require("pantry.foyer.changed").branch("## No commits yet on main\0"))
  end)

  t.it("outside a repository there is no branch", function()
    eq(nil, require("pantry.foyer.changed").branch(nil))
  end)

  t.it("the commits ahead of and behind the remote are read from the branch line", function()
    local tracking = require("pantry.foyer.changed").tracking
    eq({ ahead = 2, behind = 3 }, tracking("## main...origin/main [ahead 2, behind 3]\0"))
    eq({ ahead = 0, behind = 1 }, tracking("## main...origin/main [behind 1]\0"))
    eq({ ahead = 0, behind = 0 }, tracking("## main...origin/main\0 M one.lua\0"))
    eq(nil, tracking("## main\0"))
    eq(nil, tracking("## main...origin/main [gone]\0"))
    eq(nil, tracking(nil))
  end)

  local paths = function(files)
    return vim.tbl_map(function(file)
      return file.path
    end, files)
  end

  local listed_untracked_first = function()
    return {
      { path = "/repo/new.txt", status = "??" },
      { path = "/repo/edited.txt", status = "M" },
      { path = "/repo/newer.txt", status = "??" },
      { path = "/repo/deleted.txt", status = "D" },
    }
  end

  t.it("untracked files sit after every tracked change, whatever order git lists them in", function()
    local ordered = require("pantry.foyer.changed").ordered(listed_untracked_first(), true)
    eq({ "/repo/edited.txt", "/repo/deleted.txt", "/repo/new.txt", "/repo/newer.txt" }, paths(ordered))
  end)

  t.it("untracked files are left out when they are not wanted", function()
    local ordered = require("pantry.foyer.changed").ordered(listed_untracked_first(), false)
    eq({ "/repo/edited.txt", "/repo/deleted.txt" }, paths(ordered))
  end)
end)

local t = require("test.testutil")
local changes = require("pantry.autoreload.changes")
local eq = t.eq

t.describe("autoreload changes", function()
  t.it("changed and added lines come back as ranges", function()
    eq({ { 2, 2 }, { 4, 5 } }, changes.between({ "a", "b", "c" }, { "a", "B", "c", "d", "e" }).ranges)
  end)

  t.it("removed lines give no range", function()
    eq({}, changes.between({ "a", "b", "c" }, { "a", "c" }).ranges)
  end)

  t.it("changed and added lines are counted", function()
    eq(3, changes.between({ "a", "b", "c" }, { "a", "B", "c", "d", "e" }).count)
  end)

  t.it("removed lines are counted", function()
    eq(2, changes.between({ "a", "b", "c" }, { "a" }).count)
  end)

  t.it("the notice names each file and its changed lines", function()
    local files = { { name = "a.txt", count = 6 }, { name = "b.txt", count = 2 } }

    local notice = changes.notice(files, 80)

    eq("reloaded a.txt (6 lines), b.txt (2 lines)", notice)
  end)

  t.it("the notice says line for one line", function()
    eq("reloaded a.txt (1 line)", changes.notice({ { name = "a.txt", count = 1 } }, 80))
  end)

  t.it("files that do not fit on one line are counted at the end", function()
    local files = {}
    for i = 1, 5 do
      files[i] = { name = ("file%d.txt"):format(i), count = 2 }
    end

    local notice = changes.notice(files, 60)

    eq("reloaded file1.txt (2 lines), file2.txt (2 lines) and 3 more", notice)
  end)

  t.it("a double-width name is measured in screen cells", function()
    local files = { { name = "日本語.txt", count = 2 }, { name = "b.txt", count = 2 } }

    eq("reloaded 日本語.txt (2 lines) and 1 more", changes.notice(files, 41))
  end)

  t.it("a notice too long for the width is cut to fit", function()
    eq("", changes.notice({ { name = "a.txt", count = 2 } }, 0))
  end)

  t.it("the count of one file says file", function()
    eq("reloaded 1 file", changes.notice({ { name = ("x"):rep(50), count = 2 } }, 30))
  end)

  t.it("when no name fits the notice counts the files", function()
    local files = { { name = ("x"):rep(50), count = 2 }, { name = "b.txt", count = 2 } }

    eq("reloaded 2 files", changes.notice(files, 30))
  end)
end)

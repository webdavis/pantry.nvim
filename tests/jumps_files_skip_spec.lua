local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local Folder = require("tests.folder")
local f = Folder.browsing()
local eq = t.eq

t.describe("jumps files skip", function()
  Helpers.jumps_child()

  t.it("images, lock files and .DS_Store are skipped", function()
    local dir = Folder.make({ "a.txt", "b.PNG", "c.lock", ".DS_Store", "package-lock.json", "d.txt" })
    f.open(dir, "a.txt")
    eq("d.txt", f.press("]f"))
  end)

  t.it("a skipped file that is open still has neighbors", function()
    local dir = Folder.make({ "a.txt", "b.png", "c.txt" })
    f.open(dir, "b.png")
    eq("c.txt", f.press("]f"))
  end)

  t.it("folders are skipped and links to files are kept", function()
    local dir = Folder.make({ "a.txt", "d.txt" })
    vim.fn.mkdir(dir .. "/b", "p")
    vim.uv.fs_symlink(dir .. "/d.txt", dir .. "/c.txt")
    f.open(dir, "a.txt")
    eq("c.txt", f.press("]f"))
  end)

  t.it("files that git ignores are skipped", function()
    local dir = Folder.make({ "a.txt", "b.txt", "c.txt" })
    vim.system({ "git", "init", "-q", dir }):wait()
    vim.fn.writefile({ "b.txt" }, dir .. "/.gitignore")
    f.open(dir, "a.txt")
    eq("c.txt", f.press("]f"))
  end)
end)

local t = require("test.testutil")
local folder = require("pantry.jumps.folder")

local NOTHING_IGNORED = {}

t.describe("jumps folder", function()
  t.it("lists names with their digits in number order", function()
    local names = folder.listed({ "a10.txt", "a2.txt", "a1.txt" }, "a1.txt", NOTHING_IGNORED)

    t.eq({ "a1.txt", "a2.txt", "a10.txt" }, names)
  end)

  t.it("lists names without regard to case", function()
    local names = folder.listed({ "B.txt", "a.txt", "c.txt" }, "a.txt", NOTHING_IGNORED)

    t.eq({ "a.txt", "B.txt", "c.txt" }, names)
  end)

  t.it("leaves out images, lock files and .DS_Store", function()
    local found = { "a.txt", "b.PNG", "c.lock", ".DS_Store", "package-lock.json", "d.txt" }

    local names = folder.listed(found, "a.txt", NOTHING_IGNORED)

    t.eq({ "a.txt", "d.txt" }, names)
  end)

  t.it("leaves out the names that git ignores", function()
    local names = folder.listed({ "a.txt", "b.txt", "c.txt" }, "a.txt", { ["b.txt"] = true })

    t.eq({ "a.txt", "c.txt" }, names)
  end)

  t.it("keeps the current file even when it would be left out", function()
    local names = folder.listed({ "a.txt", "b.png", "c.txt" }, "b.png", { ["b.png"] = true })

    t.eq({ "a.txt", "b.png", "c.txt" }, names)
  end)

  t.it("steps from the current file by the offset", function()
    local names = { "a.txt", "b.txt", "c.txt" }

    t.eq({ 3, 1 }, { folder.target(names, "a.txt", 2), folder.target(names, "b.txt", -1) })
  end)

  t.it("stops at the last and the first file", function()
    local names = { "a.txt", "b.txt" }

    t.eq({ 2, 1 }, { folder.target(names, "b.txt", 3), folder.target(names, "a.txt", -1) })
  end)

  t.it("places a file that is not listed between its neighbours", function()
    local names = { "b1.txt", "b2.txt", "b10.txt", "b20.txt" }

    t.eq({ 3, 2 }, { folder.target(names, "b5.txt", 1), folder.target(names, "b5.txt", -1) })
  end)
end)

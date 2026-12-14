local t = require("test.testutil")
local folder = require("pantry.jumps.core.folder")

local NOTHING_IGNORED = {}

t.describe("jumps folder", function()
  t.it("lists names with their digits in number order", function()
    local found = { "a10.txt", "a2.txt", "a1.txt" }

    local names = folder.listed(found, "a1.txt", NOTHING_IGNORED)

    t.eq({ "a1.txt", "a2.txt", "a10.txt" }, names)
  end)

  t.it("lists names without regard to case", function()
    local found = { "B.txt", "a.txt", "c.txt" }

    local names = folder.listed(found, "a.txt", NOTHING_IGNORED)

    t.eq({ "a.txt", "B.txt", "c.txt" }, names)
  end)

  t.it("leaves out images, lock files and .DS_Store", function()
    local found = { "a.txt", "b.PNG", "c.lock", ".DS_Store", "package-lock.json", "d.txt" }

    local names = folder.listed(found, "a.txt", NOTHING_IGNORED)

    t.eq({ "a.txt", "d.txt" }, names)
  end)

  t.it("leaves out the names that git ignores", function()
    local found = { "a.txt", "b.txt", "c.txt" }

    local names = folder.listed(found, "a.txt", { ["b.txt"] = true })

    t.eq({ "a.txt", "c.txt" }, names)
  end)

  t.it("keeps the current file even when it would be left out", function()
    local found = { "a.txt", "b.png", "c.txt" }

    local names = folder.listed(found, "b.png", { ["b.png"] = true })

    t.eq({ "a.txt", "b.png", "c.txt" }, names)
  end)

  t.it("steps from the current file by the offset", function()
    local names = { "a.txt", "b.txt", "c.txt" }

    local next = folder.target(names, "a.txt", 2)
    local previous = folder.target(names, "b.txt", -1)

    t.eq({ 3, 1 }, { next, previous })
  end)

  t.it("stops at the last and the first file", function()
    local names = { "a.txt", "b.txt" }

    local last = folder.target(names, "a.txt", 3)
    local first = folder.target(names, "b.txt", -3)

    t.eq({ 2, 1 }, { last, first })
  end)

  t.it("places a file that is not listed between its neighbours", function()
    local names = { "b1.txt", "b2.txt", "b10.txt", "b20.txt" }

    local next = folder.target(names, "b5.txt", 1)
    local previous = folder.target(names, "b5.txt", -1)

    t.eq({ 3, 2 }, { next, previous })
  end)

  t.it("labels a destination with its place in the sorted folder", function()
    local names = { "a.txt", "c.txt", "b.txt" }

    local name, message = folder.destination(names, "a.txt", NOTHING_IGNORED, 2)

    t.eq({ "c.txt", "3/3 c.txt" }, { name, message })
  end)

  t.it("reports the last file without opening it again", function()
    local names = { "a.txt", "b.txt" }

    local name, message = folder.destination(names, "b.txt", NOTHING_IGNORED, 3)

    t.eq({ nil, "2/2 b.txt (last file)" }, { name, message })
  end)

  t.it("reports the first file without opening it again", function()
    local names = { "a.txt", "b.txt" }

    local name, message = folder.destination(names, "a.txt", NOTHING_IGNORED, -1)

    t.eq({ nil, "1/2 a.txt (first file)" }, { name, message })
  end)

  t.it("has no destination when all files are excluded", function()
    local names = { "a.txt", "b.pdf" }

    local name, message = folder.destination(names, "", { ["a.txt"] = true }, 1)

    t.eq({}, { name, message })
  end)
end)

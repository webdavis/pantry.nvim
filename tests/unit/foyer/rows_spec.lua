local t = require("test.testutil")
local eq = t.eq

t.describe("foyer rows", function()
  local rows = function()
    return require("pantry.foyer.rows")
  end

  t.it("uncommitted work outranks a merely recent file", function()
    local ranked = rows().rank({ { path = "/repo/committed.txt", status = "M" } }, { "/elsewhere/recent.txt" }, 9)
    eq({ { path = "/repo/committed.txt", status = "M" }, { path = "/elsewhere/recent.txt" } }, ranked)
  end)

  t.it("a file that is both changed and recent takes one row, with its status", function()
    local ranked = rows().rank({ { path = "/repo/committed.txt", status = "M" } }, { "/repo/committed.txt" }, 9)
    eq({ { path = "/repo/committed.txt", status = "M" } }, ranked)
  end)

  t.it("the row limit is respected", function()
    local changed = { { path = "/repo/one", status = "M" }, { path = "/repo/two", status = "M" } }
    local recent = { "/elsewhere/three", "/elsewhere/four" }
    eq(3, #rows().rank(changed, recent, 3))
    eq(0, #rows().rank(changed, recent, 0))
  end)

  t.it("a path is shown as its filename and its folder inside the project", function()
    eq({ "editor.lua", "lua/plugins/" }, { rows().display("/work/pantry/lua/plugins/editor.lua", "/work/pantry") })
    eq({ "README.md", "" }, { rows().display("/work/pantry/README.md", "/work/pantry") })
  end)

  t.it("the rows answer to the digits from 1", function()
    eq({ key = "1", label = "1" }, rows().key(1))
    eq({ key = "9", label = "9" }, rows().key(9))
  end)
end)

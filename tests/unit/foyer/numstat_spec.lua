local t = require("test.testutil")
local eq = t.eq

t.describe("foyer numstat", function()
  local counts = function(...)
    return require("pantry.foyer.numstat").counts({ ... }, "/repo")
  end

  t.it("each file counts its added and removed lines", function()
    eq({
      ["/repo/lua/one.lua"] = { added = 40, removed = 3 },
      ["/repo/my notes/café.md"] = { added = 0, removed = 17 },
    }, counts("40\t3\tlua/one.lua\0" .. "0\t17\tmy notes/café.md\0"))
  end)

  t.it(
    "a renamed file counts under its new name, and a binary file, whose lines git never counts, is left out",
    function()
      eq({
        ["/repo/new.lua"] = { added = 5, removed = 1 },
      }, counts("5\t1\t\0old.lua\0new.lua\0" .. "-\t-\tlogo.png\0"))
    end
  )

  t.it("the staged and the unstaged lines of a file add up", function()
    eq({ ["/repo/one.lua"] = { added = 6, removed = 4 } }, counts("4\t1\tone.lua\0", "2\t3\tone.lua\0", nil))
  end)
end)

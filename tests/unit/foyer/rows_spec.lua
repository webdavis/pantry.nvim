local t = require("test.testutil")
local rows = require("pantry.foyer.rows")
local eq = t.eq

t.describe("foyer rows", function()
  t.it("new targets take the digits from 1 to 9, then 0, and no more", function()
    local targets = {}
    for index = 1, 11 do
      table.insert(targets, "row " .. index)
    end

    local keys = rows.assign({}, targets)

    eq({ "1", "9", "0", nil }, { keys["row 1"], keys["row 9"], keys["row 10"], keys["row 11"] })
  end)

  t.it("a target keeps its digit, and a new target takes the first digit not yet given", function()
    local before = { b = "1", gone = "2" }

    local keys = rows.assign(before, { "a", "b" })

    eq({ a = "3", b = "1", gone = "2" }, keys)
    eq({ b = "1", gone = "2" }, before)
  end)
end)

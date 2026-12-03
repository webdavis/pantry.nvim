local t = require("test.testutil")
local position = require("pantry.search.position")
local eq = t.eq

t.describe("search position", function()
  t.it("the position gives the index, the total and the matches above and below", function()
    eq("4/12 · ↑3 ↓8", position.text(4, 12))
    eq("1/1 · ↑0 ↓0", position.text(1, 1))
  end)
end)

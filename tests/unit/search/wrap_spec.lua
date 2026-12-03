local t = require("test.testutil")
local wrap = require("pantry.search.wrap")
local eq = t.eq

t.describe("search wrap", function()
  t.it("the last key tells which way a search travels", function()
    eq({ "down", "up" }, { wrap.travel("n", true), wrap.travel("N", true) })
    eq({ "up", "down" }, { wrap.travel("n", false), wrap.travel("N", false) })
    eq({ "down", "up" }, { wrap.travel("*", false), wrap.travel("#", true) })
    eq({ "down", "up" }, { wrap.travel("\r", true), wrap.travel("\r", false) })
    eq(nil, wrap.travel("G", true))
  end)
end)

local t = require("test.testutil")
local measure = require("pantry.linelimit.measure")
local eq = t.eq

t.describe("linelimit measure", function()
  t.it("a short line gets nothing", function()
    eq(nil, measure("short", 20, 10, { 8 }))
  end)

  t.it("a line within near columns of the limit gets a mark after the limit", function()
    eq({ mark = 20 }, measure(("a"):rep(10), 20, 10, { 8 }))
    eq({ mark = 20 }, measure(("a"):rep(20), 20, 10, { 8 }))
  end)

  t.it("a line one column before the near range gets nothing", function()
    eq(nil, measure(("a"):rep(9), 20, 10, { 8 }))
  end)

  t.it("a line past the limit gets the count of columns over", function()
    eq({ over = 5 }, measure(("a"):rep(25), 20, 10, { 8 }))
  end)

  t.it("a tab counts up to the next tabstop", function()
    eq({ over = 3 }, measure("\t" .. ("a"):rep(15), 20, 10, { 8 }))
    eq({ mark = 20 }, measure("ab\tc", 20, 15, { 4 }))
  end)

  t.it("each tab takes the next width of 'vartabstop', and the last width repeats", function()
    eq({ over = 1 }, measure("\t\t\ta", 20, 10, { 10, 5 }))
    eq({ mark = 20 }, measure(("a"):rep(11) .. "\ta", 20, 4, { 10, 5 }))
  end)

  t.it("a wide character counts as two columns", function()
    eq({ over = 2 }, measure(("界"):rep(11), 20, 10, { 8 }))
  end)
end)

local t = require("test.testutil")
local tab_stops = require("tests.helpers.sticky_layers")("core.tab_stops")
local eq = t.eq

t.describe("sticky-context tab stops", function()
  t.it("start after the gutter", function()
    eq("12,8", tab_stops.behind({ 8 }, 4, 0))
  end)

  t.it("move left with the text, past the stops that scrolled off", function()
    eq("10,8", tab_stops.behind({ 8 }, 4, 10))
  end)

  t.it("keep the widths of 'vartabstop' in order and repeat the last", function()
    eq("6,4,8", tab_stops.behind({ 2, 4, 8 }, 4, 0))
    eq("9,8", tab_stops.behind({ 2, 4, 8 }, 4, 9))
    eq("5,8", tab_stops.behind({ 2, 4, 8 }, 4, 5))
  end)
end)

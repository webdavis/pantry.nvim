local t = require("test.testutil")
local short_window = require("tests.helpers.sticky_layers")("core.short_window")

local rooms = function(visits)
  local steady = short_window.new()
  return vim.tbl_map(function(visit)
    return steady.steady_room(1, visit[1], visit[2])
  end, visits)
end

t.describe("sticky-context short windows", function()
  t.it("calls a window under eight rows short", function()
    t.eq({ true, false }, { short_window.is(7), short_window.is(8) })
  end)

  t.it("takes less room at once, and more only after four lines that have it", function()
    t.eq({ 3, 1, 1, 1, 1, 3 }, rooms({ { 10, 3 }, { 11, 1 }, { 12, 3 }, { 13, 3 }, { 14, 3 }, { 15, 3 } }))
  end)

  t.it("takes the latest room of a line that it looks at again", function()
    t.eq({ 1, 3 }, rooms({ { 10, 1 }, { 10, 3 } }))
  end)

  t.it("starts again when the cursor jumps", function()
    t.eq({ 1, 3 }, rooms({ { 10, 1 }, { 20, 3 } }))
  end)

  t.it("starts again in a window that is forgotten, and keeps windows apart", function()
    local steady = short_window.new()
    steady.steady_room(1, 10, 1)
    steady.steady_room(2, 10, 2)

    steady.forget(1)

    t.eq({ 3, 2 }, { steady.steady_room(1, 11, 3), steady.steady_room(2, 11, 3) })
  end)
end)

local t = require("test.testutil")
local pins = require("tests.helpers.sticky_layers")("core.pins")

local scope = function(line, kind)
  return { line = line, kind = kind or "condition" }
end

local lines_of = function(chosen)
  return vim.tbl_map(function(pinned)
    return pinned.line
  end, chosen.pinned)
end

t.describe("sticky-context pins", function()
  t.it("pins every scope when they all fit", function()
    local chain = { scope(1, "function"), scope(4), scope(9) }

    local chosen = pins.choose(chain, { height = 4, room = 10 })

    t.eq({ 1, 4, 9 }, lines_of(chosen))
  end)

  t.it("pins the scopes nearest the cursor when there are more than fit", function()
    local chain = { scope(1), scope(4), scope(9), scope(12) }

    local chosen = pins.choose(chain, { height = 2, room = 10 })

    t.eq({ 9, 12 }, lines_of(chosen))
  end)

  t.it("counts the scopes it left out", function()
    local chain = { scope(1), scope(4), scope(9), scope(12) }

    local chosen = pins.choose(chain, { height = 3, room = 10 })

    t.eq(1, chosen.hidden)
  end)

  t.it("pins no more scopes than there is room above the cursor", function()
    local chain = { scope(1), scope(4), scope(9) }

    local chosen = pins.choose(chain, { height = 4, room = 2 })

    t.eq({ 4, 9 }, lines_of(chosen))
  end)

  t.it("keeps the outermost function when it would be left out", function()
    local chain = { scope(1, "data"), scope(3, "function"), scope(5), scope(8, "function"), scope(9), scope(12) }

    local chosen = pins.choose(chain, { height = 3, room = 10 })

    t.eq({ 3, 9, 12 }, lines_of(chosen))
  end)

  t.it("keeps the top-level key in a file with no functions", function()
    local root = scope(1, "data")
    local servers = scope(2, "key")
    local chain = { root, servers, scope(3, "data"), scope(4, "data"), scope(5, "data") }

    local chosen = pins.choose(chain, { height = 3, room = 10 })

    t.eq({ 2, 4, 5 }, lines_of(chosen))
  end)

  t.it("pins nothing when there is no room above the cursor", function()
    local chain = { scope(1, "function"), scope(4) }

    local chosen = pins.choose(chain, { height = 4, room = 0 })

    t.eq({}, lines_of(chosen))
  end)

  t.it("pins only the function the cursor is in at a height of one", function()
    local chain = { scope(1, "function"), scope(4), scope(9) }

    local chosen = pins.choose(chain, { height = 1, room = 10 })

    t.eq({ 1 }, lines_of(chosen))
  end)

  t.it("pins only the scopes that have scrolled off the top of the window", function()
    local chain = { scope(1), scope(4), scope(9) }

    local chosen = pins.choose(chain, { height = 4, room = 10, top_line = 5 })

    t.eq({ 1, 4 }, lines_of(chosen))
  end)

  t.it("pins a scope that the header itself covers", function()
    local chain = { scope(1), scope(5), scope(6), scope(9) }

    local chosen = pins.choose(chain, { height = 4, room = 10, top_line = 5 })

    t.eq({ 1, 5, 6 }, lines_of(chosen))
  end)

  t.it("keeps the top-level section of a document with no functions", function()
    local chain = { scope(1, "section"), scope(3, "section"), scope(5, "data"), scope(7, "data") }

    local chosen = pins.choose(chain, { height = 3, room = 10 })

    t.eq({ 1, 5, 7 }, lines_of(chosen))
  end)
end)

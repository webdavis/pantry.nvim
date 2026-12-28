local t = require("test.testutil")
local pins = require("tests.helpers.sticky_layers")("core.pins")

local scope = function(line, kind, row)
  return { line = line, kind = kind or "condition", row = row }
end

local lines_of = function(chosen)
  return vim.tbl_map(function(pinned)
    return pinned.line
  end, chosen.pinned)
end

local pin_from_sample = function(language, file, cursor)
  local source = vim.fn.readfile("tests/unit/blocks/samples/" .. file)
  local root, kind_of = require("pantry.blocks").parse(table.concat(source, "\n"), language)
  local row, column = cursor - 1, #source[cursor] - 1
  local node = root:named_descendant_for_range(row, column, row, column)
  local chain = require("pantry.blocks.scopes").chain(node, kind_of, nil, nil, row, column)
  for _, block in ipairs(chain) do
    block.text = source[block.line]
  end
  local eligible = require("tests.helpers.sticky_layers")("core.lines").worth_pinning(chain, cursor)
  return pins.choose(eligible, { height = 1, room = 1 }).pinned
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

  t.it("keeps the top-level JSON key when nested keys fill the header", function()
    local chain = { scope(1, "data"), scope(2, "key"), scope(3, "key"), scope(4, "key") }

    local chosen = pins.choose(chain, { height = 2, room = 3 })

    t.eq({ 2, 4 }, lines_of(chosen))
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

  t.it("pins a split Dart signature at a height of one and keeps the body's end", function()
    local pinned = pin_from_sample("dart", "sample.dart", 65)

    t.eq({ { line = 60, last = 75, kind = "function", text = "int choose(" } }, pinned)
  end)

  t.it("pins only the scopes that have scrolled off the top of the window", function()
    local chain = { scope(1, nil, -1), scope(4, nil, -1), scope(9, nil, 4) }

    local chosen = pins.choose(chain, { height = 4, room = 10 })

    t.eq({ 1, 4 }, lines_of(chosen))
  end)

  t.it("pins a scope that the header itself covers", function()
    local chain = { scope(1, nil, -1), scope(5, nil, 0), scope(6, nil, 1), scope(9, nil, 4) }

    local chosen = pins.choose(chain, { height = 4, room = 10 })

    t.eq({ 1, 5, 6 }, lines_of(chosen))
  end)

  t.it("pins a scope that the fact row or the teeth cover", function()
    local chain = { scope(9, "function", -1), scope(12, nil, 2) }

    local chosen = pins.choose(chain, { height = 4, room = 10, covered_rows = 2 })

    t.eq({ 9, 12 }, lines_of(chosen))
  end)

  t.it("keeps the top-level section of a document with no functions", function()
    local chain = { scope(1, "section"), scope(3, "section"), scope(5, "data"), scope(7, "data") }

    local chosen = pins.choose(chain, { height = 3, room = 10 })

    t.eq({ 1, 5, 7 }, lines_of(chosen))
  end)

  t.it("names the innermost pinned line whose block holds the lit block", function()
    local pinned = { { line = 3, last = 13 }, { line = 4, last = 12 }, { line = 5, last = 11 } }

    local line = pins.opening(pinned, { first = 6, last = 10 })

    t.eq(5, line)
  end)

  t.it("pins the C++ function instead of its same-line template wrapper", function()
    local pinned = pin_from_sample("cpp", "sample.cpp", 70)

    t.eq({ { line = 68, last = 73, kind = "function", text = "template <typename T> T pick(T value) {" } }, pinned)
  end)
end)

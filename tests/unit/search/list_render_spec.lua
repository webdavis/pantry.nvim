local t = require("test.testutil")
local render = require("pantry.search.list.render")
local eq = t.eq

t.describe("search list render", function()
  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  local lines = {}
  for row = 1, 100 do
    lines[row] = "line " .. row
  end
  lines[9] = "    foo = 1"
  lines[100] = "\treturn foo + foo"

  local one = { { buf = 3, name = "a.lua", lines = lines, matches = { at(8, 4), at(99, 8), at(99, 14) } } }

  t.it("a row holds the right-aligned line number and the text without its indent", function()
    eq({ "  9  foo = 1", "100  return foo + foo", "100  return foo + foo" }, render.rows(one).lines)
  end)

  t.it("a row keeps the indent its line's first match takes in", function()
    local group = { buf = 1, name = "a", lines = { "    foo", "        bar" }, matches = {} }
    group.matches =
      { { row = 0, col = 2, end_col = 7 }, { row = 0, col = 4, end_col = 7 }, { row = 1, col = 0, end_col = 8 } }
    local laid = render.rows({ group })
    eq({ "1    foo", "1    foo", "2          bar" }, laid.lines)
    eq({
      { 0, 0, 1, "PantrySearchListLine" },
      { 0, 3, 8, "PantrySearchListMatch" },
      { 1, 0, 1, "PantrySearchListLine" },
      { 1, 5, 8, "PantrySearchListMatch" },
      { 2, 0, 1, "PantrySearchListLine" },
      { 2, 3, 11, "PantrySearchListMatch" },
    }, vim.list_slice(laid.marks, 1, 6))
  end)

  t.it("the line number and the matched part of each row are marked", function()
    eq({
      { 0, 0, 3, "PantrySearchListLine" },
      { 0, 5, 8, "PantrySearchListMatch" },
      { 1, 0, 3, "PantrySearchListLine" },
      { 1, 12, 15, "PantrySearchListMatch" },
      { 2, 0, 3, "PantrySearchListLine" },
      { 2, 18, 21, "PantrySearchListMatch" },
    }, render.rows(one).marks)
  end)

  t.it("each row remembers the buffer and the match it shows", function()
    local places = render.rows(one).places
    eq({ buf = 3, match = one[1].matches[2], shift = 4 }, places[2])
    eq(true, rawequal(places[3].match, one[1].matches[3]))
  end)

  t.it("matches from several buffers are grouped under their file names", function()
    local two = {
      { buf = 3, name = "a.lua", lines = { "foo" }, matches = { at(0, 0) } },
      { buf = 7, name = "lib/b.lua", lines = { "x", "  foo" }, matches = { at(1, 2) } },
    }
    local laid = render.rows(two, true)
    eq({ "a.lua", "1  foo", "lib/b.lua", "2  foo" }, laid.lines)
    eq({ 0, 0, 5, "PantrySearchListFile" }, laid.marks[1])
    eq({ nil, 3, nil, 7 }, { laid.places[1], laid.places[2].buf, laid.places[3], laid.places[4].buf })
    eq(2, #render.rows(two).lines)
  end)

  t.it("the title names the pattern and counts the matches", function()
    eq('matches for "foo" (3)', render.title("foo", one))
    eq('matches for "x" (0)', render.title("x", {}))
  end)

  t.it("the line of a match is found among the rows", function()
    local laid = render.rows(one, true)
    eq(3, render.line_of(laid.places, 3, one[1].matches[2]))
    eq(nil, render.line_of(laid.places, 9, one[1].matches[2]))
    eq(nil, render.line_of(laid.places, 3, at(0, 0)))
  end)

  t.it("the layout says in which column the text of a row starts", function()
    eq(5, render.rows(one).text_col)
  end)
end)

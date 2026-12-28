local t = require("test.testutil")
local scope = require("pantry.focus.core.scope")

local make_sut = function(row, line, last)
  return function(ancestors)
    return scope.tree(ancestors, row, line, scope.indent(line), last)
  end
end

local paragraph = function(lines, row)
  return scope.paragraph(function(at)
    return lines[at + 1]
  end, row, #lines - 1)
end

t.describe("focus scope", function()
  t.it("starts at the first syntax block while keeping the cursor line as a level", function()
    local chain_at_cursor = make_sut(3, "    print(a)", 7)
    local ancestors = { { 3, 4, 3, 12 }, { 2, 2, 4, 5 }, { 0, 0, 7, 11 } }

    local chain, start = chain_at_cursor(ancestors)

    t.eq({ first = 2, last = 4 }, chain[start])
    t.eq({ first = 3, last = 3 }, chain[start - 1])
  end)

  t.it("skips syntax nodes that leave code before them on the cursor line", function()
    local chain_at_cursor = make_sut(2, "  local x = 7", 5)
    local ancestors = { { 2, 12, 2, 13 }, { 1, 0, 3, 3 } }

    local chain = chain_at_cursor(ancestors)

    t.eq({ first = 1, last = 3 }, chain[1])
  end)

  t.it("skips syntax nodes that leave code after them on the cursor line", function()
    local chain_at_cursor = make_sut(2, "  f() + g()", 5)
    local ancestors = { { 2, 2, 2, 5 }, { 1, 0, 3, 3 } }

    local chain = chain_at_cursor(ancestors)

    t.eq({ first = 1, last = 3 }, chain[1])
  end)

  t.it("keeps a line whose syntax node is followed only by whitespace and separators", function()
    local chain_at_cursor = make_sut(2, "    f(), ; ", 5)
    local ancestors = { { 2, 4, 2, 7 }, { 0, 0, 5, 1 } }

    local chain = chain_at_cursor(ancestors)

    t.eq({ first = 2, last = 2 }, chain[1])
  end)

  t.it("excludes the next line when a syntax range ends at its first column", function()
    local chain_at_cursor = make_sut(2, "  f()", 5)
    local ancestors = { { 1, 0, 4, 0 } }

    local chain = chain_at_cursor(ancestors)

    t.eq({ first = 1, last = 3 }, chain[1])
  end)

  t.it("skips repeated row ranges and keeps the whole file as the widest level", function()
    local chain_at_cursor = make_sut(2, "  f()", 8)
    local ancestors = { { 2, 2, 2, 5 }, { 2, 0, 2, 5 }, { 1, 0, 4, 1 }, { 1, 0, 5, 0 }, { 0, 0, 9, 0 } }

    local chain = chain_at_cursor(ancestors)

    t.eq({ { first = 2, last = 2 }, { first = 1, last = 4 }, { first = 0, last = 8 } }, chain)
  end)

  t.it("keeps a single-line syntax scope as the default when only the file is wider", function()
    local chain_at_cursor = make_sut(0, "f()", 2)
    local ancestors = { { 0, 0, 0, 3 } }

    local chain, start = chain_at_cursor(ancestors)

    t.eq({ first = 0, last = 0 }, chain[start])
  end)

  t.it("lights the whole file when a parser returns no node", function()
    local chain_at_cursor = make_sut(2, "", 5)

    local chain, start = chain_at_cursor({})

    t.eq({ { first = 0, last = 5 } }, chain)
    t.eq({ first = 0, last = 5 }, chain[start])
  end)

  t.it("uses whitespace-only lines to separate paragraphs", function()
    local lines = { "previous", "", "one", "two", "  \t", "next" }

    local chain, start = paragraph(lines, 3)

    t.eq({ first = 2, last = 3 }, chain[start])
    t.eq({ first = 0, last = 5 }, chain[start + 1])
  end)

  t.it("lights only the cursor line when it is between paragraphs", function()
    local lines = { "previous", "", "  ", "next" }

    local chain, start = paragraph(lines, 2)

    t.eq({ first = 2, last = 2 }, chain[start])
  end)

  t.it("keeps only one level when a paragraph fills the buffer", function()
    local lines = { "one", "two" }

    local chain = paragraph(lines, 0)

    t.eq({ { first = 0, last = 1 } }, chain)
  end)
end)

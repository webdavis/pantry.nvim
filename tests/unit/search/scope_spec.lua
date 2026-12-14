local t = require("test.testutil")
local make_scope = require("pantry.search.scope").new
local buffer = require("tests.helpers.search").buffer
local eq = t.eq

t.describe("search scope", function()
  local make_sut = function(spent)
    return make_scope({}, {}, function()
      return spent or function()
        return false
      end
    end)
  end

  local lua_buffer = function(lines)
    local buf = buffer(lines)
    vim.treesitter.start(buf, "lua")
    vim.treesitter.get_parser(buf):parse()
    return buf
  end

  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  t.it("syntax() limits the matches to one kind, and cycles without a kind", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    local found = { at(0, 6), at(0, 13), at(0, 21) }
    eq(found, scope.apply(buf, found))
    eq("comments", scope.syntax("comments"))
    eq({ found[3] }, scope.apply(buf, found))
    eq("strings", scope.syntax())
    eq({ found[2] }, scope.apply(buf, found))
  end)

  t.it("here() limits the matches to the block around the cursor until it is called again", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 1", "local function f()", "  return foo + foo", "end", "print(foo)" })
    local found = { at(0, 6), at(2, 9), at(2, 15), at(4, 6) }
    eq({ 1, 0, 3, 3 }, scope.here(buf, { row = 2, col = 4 }))
    eq({ found[2], found[3] }, scope.apply(buf, found))
    eq(nil, scope.here(buf, { row = 0, col = 0 }))
    eq(found, scope.apply(buf, found))
  end)

  t.it("the block scope moves with the text when lines are added above it", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local function f()", "  return foo", "end", "print(foo)" })
    scope.here(buf, { row = 1, col = 2 })
    vim.api.nvim_buf_set_lines(buf, 0, 0, false, { "-- foo", "-- foo" })
    local found = { at(0, 3), at(1, 3), at(3, 9), at(5, 6) }
    eq({ found[3] }, scope.apply(buf, found))
  end)

  t.it("apply() filters new matches even when the syntax scope stays the same", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    local found = { at(0, 6), at(0, 13), at(0, 21) }
    scope.syntax("strings")
    eq({ found[2] }, scope.apply(buf, found))

    local kept = scope.apply(buf, { found[1] })

    eq({}, kept)
  end)

  t.it("apply() keeps how many rows a stopped count read", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    local found = { at(0, 6), at(0, 13), at(0, 21), scanned = 1 }
    scope.syntax("comments")

    local kept = scope.apply(buf, found)

    eq(1, kept.scanned)
  end)

  t.it("a whole count looks at every match the time budget left out", function()
    local scope = make_sut(function()
      return true
    end)
    local buf = lua_buffer(vim.split(("-- foo\n"):rep(150), "\n", { trimempty = true }))
    local found = {}
    for row = 0, 149 do
      found[row + 1] = at(row, 3)
    end
    scope.syntax("comments")

    local partial = scope.apply(buf, found)
    local whole = scope.apply(buf, found, true)

    eq({ 100, 100, 150 }, { #partial, partial.scanned, #whole })
  end)

  t.it("label() names the scopes that limit a buffer", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local function f()", "  return foo", "end" })
    local whole = scope.label(buf)

    scope.syntax("comments")
    local syntax = scope.label(buf)
    scope.here(buf, { row = 1, col = 2 })
    local both = scope.label(buf)
    scope.syntax("all")
    local block = scope.label(buf)

    eq({ nil, "comments", "comments in block", "in block" }, { whole, syntax, both, block })
  end)

  t.it("allows() tells whether one match is inside the scope", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    scope.syntax("comments")

    local allowed = { scope.allows(buf, at(0, 6)), scope.allows(buf, at(0, 21)) }

    eq({ false, true }, allowed)
  end)
end)

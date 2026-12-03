local t = require("test.testutil")
local make_scope = require("pantry.search.scope").new
local buffer = require("tests.helpers.search").buffer
local eq = t.eq

t.describe("search scope", function()
  local make_sut = function()
    return make_scope({}, {})
  end

  local lua_buffer = function(lines)
    local buf = buffer(lines)
    vim.treesitter.start(buf, "lua")
    return buf
  end

  local at = function(row, col)
    return { row = row, col = col, end_col = col + 3 }
  end

  t.it("syntax() limits the matches to one kind, and cycles without a kind", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    local found = { at(0, 6), at(0, 13), at(0, 21) }
    eq(true, rawequal(scope.apply(buf, found), found))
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
    eq(true, rawequal(scope.apply(buf, found), found))
  end)

  t.it("the block scope moves with the text when lines are added above it", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local function f()", "  return foo", "end", "print(foo)" })
    scope.here(buf, { row = 1, col = 2 })
    vim.api.nvim_buf_set_lines(buf, 0, 0, false, { "-- foo", "-- foo" })
    local found = { at(0, 3), at(1, 3), at(3, 9), at(5, 6) }
    eq({ found[3] }, scope.apply(buf, found))
  end)

  t.it("apply() filters a scan once while the scope stays the same", function()
    local scope = make_sut()
    local buf = lua_buffer({ "local foo = 'foo' -- foo" })
    local found = { at(0, 6), at(0, 13), at(0, 21) }
    scope.syntax("code")
    local first = scope.apply(buf, found)
    eq(true, rawequal(scope.apply(buf, found), first))
    scope.syntax("strings")
    eq({ found[2] }, scope.apply(buf, found))
    eq({}, scope.apply(buf, { found[1] }))
  end)
end)

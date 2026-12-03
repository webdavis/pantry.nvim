local t = require("test.testutil")
local scopes = require("pantry.blocks.scopes")
local lua_list = require("pantry.blocks.languages.lua")

local lua_kinds = function(node)
  return lua_list[node:type()]
end

local chain_at_cursor = function(marked, language, kinds)
  local before = marked:match("^(.-)|")
  local source = marked:gsub("|", "", 1)
  local row = select(2, before:gsub("\n", ""))
  local column = #before:match("[^\n]*$")
  local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
  local node = root:named_descendant_for_range(row, column, row, column)
  return scopes.chain(node, kinds)
end

local starts_of = function(chain)
  local starts = {}
  for index, scope in ipairs(chain) do
    starts[index] = { line = scope.line, kind = scope.kind }
  end
  return starts
end

t.describe("blocks scopes", function()
  t.it("names the function the cursor is in", function()
    local source = [[
local function greet(name)
  print(name)
  |print("done")
end]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ { line = 1, kind = "function" } }, starts_of(chain))
  end)

  t.it("lists the enclosing blocks of a Lua file from the outside in", function()
    local source = [[
local M = {
  run = function(items)
    for _, item in ipairs(items) do
      while item.busy do
        repeat
          if item.ready then
            |item:go()
          end
        until item.done
      end
    end
  end,
}]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({
      { line = 1, kind = "data" },
      { line = 2, kind = "function" },
      { line = 3, kind = "loop" },
      { line = 4, kind = "loop" },
      { line = 5, kind = "loop" },
      { line = 6, kind = "condition" },
    }, starts_of(chain))
  end)

  t.it("includes a block that starts on the cursor line", function()
    local source = [[
local function greet(name)
  if name th|en
    print(name)
  end
end]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ { line = 1, kind = "function" }, { line = 2, kind = "condition" } }, starts_of(chain))
  end)

  t.it("keeps both blocks that start on the same line", function()
    local source = [[
local handlers = { function()
  |print("first")
end }]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ { line = 1, kind = "data" }, { line = 1, kind = "function" } }, starts_of(chain))
  end)

  t.it("says on which line each block ends", function()
    local source = [[
local function greet(name)
  if name then
    |print(name)
  end
end
print("after")]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ 5, 4 }, { chain[1].last, chain[2].last })
  end)

  t.it("does not use an anonymous keyword as a block name", function()
    local source = "return 1"
    local root = vim.treesitter.get_string_parser(source, "lua"):parse()[1]:root()
    local statement = root:named_child(0)
    local keyword = statement:child(0)
    local definition = {
      field = function(_, field)
        return field == "name" and { keyword } or {}
      end,
      start = function()
        return statement:start()
      end,
      range = function()
        return statement:range()
      end,
      parent = function() end,
    }

    local chain = scopes.chain(definition, function()
      return "function"
    end, source)

    t.eq({ { line = 1, last = 1, kind = "function" } }, chain)
  end)

  t.it("lists every block of a tree with its first and last line", function()
    local source = [[
local function greet(name)
  if name then
    print(name)
  end
end

local words = {
  "a",
}]]
    local root = vim.treesitter.get_string_parser(source, "lua"):parse()[1]:root()

    local found = scopes.all(root, lua_kinds)

    t.eq({ { first = 1, last = 5 }, { first = 2, last = 4 }, { first = 7, last = 9 } }, found)
  end)
end)

local t = require("test.testutil")
local scopes = require("pantry.sticky-context.read.scopes")
local lua_list = require("pantry.sticky-context.languages.lua")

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
  return scopes.chain(node, row + 1, kinds)
end

t.describe("sticky-context scopes", function()
  t.it("names the function the cursor is in", function()
    local source = [[
local function greet(name)
  print(name)
  |print("done")
end]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ { line = 1, kind = "function" } }, chain)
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
    }, chain)
  end)

  t.it("leaves out a block that starts on the cursor line", function()
    local source = [[
local function greet(name)
  if name th|en
    print(name)
  end
end]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ { line = 1, kind = "function" } }, chain)
  end)

  t.it("lists one block for a line that starts two", function()
    local source = [[
local handlers = { function()
  |print("first")
end }]]

    local chain = chain_at_cursor(source, "lua", lua_kinds)

    t.eq({ { line = 1, kind = "data" } }, chain)
  end)
end)

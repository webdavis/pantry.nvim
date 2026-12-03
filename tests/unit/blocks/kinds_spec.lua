local t = require("test.testutil")
local Kinds = require("pantry.blocks.kinds")
local scopes = require("pantry.blocks.scopes")

local SOURCE = [[
local function greet(name)
  if name then
    local words = {
      name,
    }
  end
end]]

local CURSOR_LINE = 4

local make_sut = function(sources)
  return Kinds.new({
    list = function()
      return sources.list
    end,
    folds = function()
      return sources.folds and vim.treesitter.query.parse("lua", sources.folds)
    end,
  })
end

local chain_with = function(sut)
  local root = vim.treesitter.get_string_parser(SOURCE, "lua"):parse()[1]:root()
  local row = CURSOR_LINE - 1
  local node = root:named_descendant_for_range(row, 6, row, 6)
  local chain = {}
  for _, scope in ipairs(scopes.chain(node, sut.at("lua", root, SOURCE, row))) do
    chain[#chain + 1] = ("%d %s"):format(scope.line, scope.kind)
  end
  return chain
end

t.describe("blocks kinds", function()
  t.it("takes the kinds from the list of the language", function()
    local sut = make_sut({ list = { function_declaration = "function" }, folds = "(if_statement) @fold" })

    t.eq({ "1 function" }, chain_with(sut))
  end)

  t.it("starts the block at its opener and ends it at the body", function()
    local sut = make_sut({
      list = {
        block = function(node)
          if node:parent():type() == "if_statement" then
            return "function", node:prev_named_sibling()
          end
        end,
      },
    })
    local root = vim.treesitter.get_string_parser(SOURCE, "lua"):parse()[1]:root()
    local kind_of = sut.at("lua", root, SOURCE, CURSOR_LINE - 1)
    local node = root:named_descendant_for_range(3, 6, 3, 6)

    local chain = scopes.chain(node, kind_of)
    local ranges = scopes.all(root, kind_of)
    local first, last = scopes.find_function(root, kind_of, 2, 2, 5, 5)

    t.eq({ { line = 2, last = 5, kind = "function" } }, chain)
    t.eq({ { first = 2, last = 5 } }, ranges)
    t.eq({ 2, 5 }, { first, last })
  end)

  t.it("takes the folding rules for a language with no list", function()
    local sut = make_sut({ folds = "[(function_declaration) (table_constructor)] @fold" })

    t.eq({ "1 block", "3 block" }, chain_with(sut))
  end)

  t.it("takes every node that spans lines for a language with neither", function()
    local sut = make_sut({})

    t.eq({
      "1 block",
      "1 block",
      "2 block",
      "2 block",
      "3 block",
      "3 block",
      "3 block",
      "3 block",
      "3 block",
    }, chain_with(sut))
  end)
end)

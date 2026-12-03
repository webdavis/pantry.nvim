local t = require("test.testutil")
local Kinds = require("pantry.blocks.kinds")
local scopes = require("pantry.blocks.scopes")
local fake = require("tests.helpers.sticky_lsp")
local Lsp = require("pantry.sticky-context.read.lsp")
local wording = require("pantry.sticky-context.present.wording")

local make_sut

t.describe("sticky-context LSP subjects", function()
  t.it("treats a multiline TypeScript method as a function, even without folds", function()
    local pinned = make_sut("typescript", "method_definition")

    local chain = pinned()

    t.eq("function", chain[1].kind)
  end)

  t.it("names the Go interface a concrete method implements instead of counting it", function()
    local read = fake.go_reader(Lsp.new)

    local values = read()

    t.eq("implements Display", values and values.family and wording.of({ name = "family", value = values.family }))
  end)

  t.it("treats a Ruby method as a function so it can get a family fact", function()
    local pinned = make_sut("ruby", "method")

    local chain = pinned()

    t.eq("function", chain[1].kind)
  end)
end)

make_sut = function(language, node_type)
  local root = {
    type = function()
      return node_type
    end,
    start = function()
      return 0
    end,
    range = function()
      return 0, 0, 2, 1
    end,
    named = function()
      return true
    end,
    parent = function() end,
  }
  local kinds = Kinds.new({
    list = function() end,
    folds = function() end,
  })
  return function()
    return scopes.chain(root, kinds.at(language, root, ""))
  end
end

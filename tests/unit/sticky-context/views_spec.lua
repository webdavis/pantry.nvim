local t = require("test.testutil")
local views = require("tests.helpers.sticky_layers")("core.views")

local kinds_of = function(chain)
  local kinds = {}
  for index, scope in ipairs(chain) do
    kinds[index] = scope.kind
  end
  return kinds
end

local chain_of = function(...)
  local chain = {}
  for line, kind in ipairs({ ... }) do
    chain[line] = { line = line, kind = kind }
  end
  return chain
end

t.describe("sticky-context views", function()
  t.it("keeps every scope in the view of everything", function()
    local chain = chain_of("class", "function", "loop", "condition")

    t.eq({ "class", "function", "loop", "condition" }, kinds_of(views.show(chain, "everything")))
  end)

  t.it("keeps classes, functions and keys in the definitions view", function()
    local chain = chain_of("class", "function", "loop", "key", "section", "condition", "data", "block")

    t.eq({ "class", "function", "key", "section" }, kinds_of(views.show(chain, "definitions")))
  end)
end)

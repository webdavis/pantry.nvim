local t = require("test.testutil")
local blocks = require("pantry.blocks")
local scopes = require("pantry.blocks.scopes")

t.describe("zig blocks", function()
  t.it("identifies the scopes around a statement", function()
    local text = table.concat(vim.fn.readfile("tests/unit/blocks/samples/sample.zig"), "\n")
    local root, kind_of = blocks.parse(text, "zig")
    local cursor = root:named_descendant_for_range(2, 10, 2, 10)

    local chain = {}
    for _, scope in ipairs(scopes.chain(cursor, kind_of)) do
      chain[#chain + 1] = ("%d %s"):format(scope.line, scope.kind)
    end

    t.eq({ "1 function", "2 condition" }, chain)
  end)
end)

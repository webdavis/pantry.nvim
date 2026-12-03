local t = require("test.testutil")

local PYTHON = [[
class TestBilling:
    @pytest.mark.parametrize('amount', [5, 10])
    def test_total(self, amount):
        assert total(amount) == amount
]]

local make_sut

t.describe("sticky-context test blocks", function()
  t.it("takes a parametrized test's name and class from the block enclosing the cursor", function()
    local read = make_sut(PYTHON, "python", "tests/test_billing.py")

    local block = read({ 4, 15 })

    t.eq({ name = "test_total", groups = { "TestBilling" }, line = 3, column = 4 }, block)
  end)
end)

make_sut = function(source, language, file)
  local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
  local test_block = require("pantry.sticky-context.read.test_block")
  local text = function(node)
    return vim.treesitter.get_node_text(node, source)
  end
  return function(cursor)
    return test_block.at(root, language, cursor, file, text)
  end
end

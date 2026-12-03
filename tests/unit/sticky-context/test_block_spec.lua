local t = require("test.testutil")

local PYTHON = [[
class TestBilling:
    @pytest.mark.parametrize('amount', [5, 10])
    def test_total(self, amount):
        assert total(amount) == amount
]]

local LUA = [[
describe("numbers", function()
  context("small inputs", function()
    it("adds", function()
      assert(1 + 1 == 2)
    end)
  end)
end)
]]

local make_sut

t.describe("sticky-context test blocks", function()
  t.it("takes a parametrized test's name and class from the block enclosing the cursor", function()
    local read = make_sut(PYTHON, "python", "tests/test_billing.py")

    local block = read({ 4, 15 })

    t.eq({ name = "test_total", groups = { "TestBilling" }, line = 3, column = 4 }, block)
  end)

  t.it("uses the surrounding Busted groups instead of the report's old line numbers", function()
    local read = make_sut(LUA, "lua", "spec/calc_spec.lua")
    local result = require("tests.helpers.sticky_layers")("core.test_result")
    local records = {
      { class = "spec.calc_spec_lua:42", name = "numbers small inputs adds", status = "failed", time = 100 },
      { class = "spec.calc_spec_lua:3", name = "numbers large inputs adds", status = "passed", time = 200 },
    }

    local block = read({ 4, 10 })
    block.language, block.file, block.relative = "lua", "/root/spec/calc_spec.lua", "spec/calc_spec.lua"
    local found = result.latest(records, block)

    t.eq({ status = "failed", time = 100 }, found)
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

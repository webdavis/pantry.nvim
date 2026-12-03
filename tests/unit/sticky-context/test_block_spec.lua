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

local BASH = [[
test_saves_bytes() {
  assert_same "two" "two"
}
]]

local RUST = [[
#[cfg(test)]
mod arithmetic {
    #[tokio::test]
    async fn adds() {
        assert_eq!(2, 1 + 1);
    }
}
]]

local SWIFT = [[
@Suite struct Prices {
  @Test("calculates tax") func addsTax() {
    #expect(1 == 1)
  }
}
]]

local JAVASCRIPT = [[
describe("prices", () => {
  test.only("adds tax", () => {
    expect(1 + 1).toBe(2)
  })
})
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

  t.it("recognizes the Bashunit test behind a human-readable report title", function()
    local read = make_sut(BASH, "bash", "spec/reader.test.sh")
    local result = require("tests.helpers.sticky_layers")("core.test_result")
    local records = { { file = "./spec/reader.test.sh", name = "Saves bytes", status = "passed", time = 300 } }

    local block = read({ 2, 5 })
    block.language, block.file, block.relative = "bash", "/root/spec/reader.test.sh", "spec/reader.test.sh"
    local found = result.latest(records, block)

    t.eq({ status = "passed", time = 300 }, found)
  end)

  t.it("matches a fileless nextest case by binary before its module-qualified name", function()
    local read = make_sut(RUST, "rust", "src/lib.rs")
    local result = require("tests.helpers.sticky_layers")("core.test_result")
    local records = {
      { class = "calc::basic", name = "arithmetic::adds", status = "failed", time = 500 },
      { class = "calc", name = "arithmetic::adds", status = "passed", time = 400 },
    }

    local block = read({ 5, 10 })
    block.language, block.file, block.relative = "rust", "/root/src/lib.rs", "src/lib.rs"
    block.rust_target = { binary = "calc" }
    local found = result.latest(records, block)

    t.eq({ status = "passed", time = 400 }, found)
  end)

  t.it("matches Swift Testing's function name rather than its display name", function()
    local read = make_sut(SWIFT, "swift", "Tests/BillingTests/Prices.swift")
    local result = require("tests.helpers.sticky_layers")("core.test_result")
    local records = { { class = "BillingTests.Prices", name = "addsTax()", status = "passed", time = 500 } }

    local block = read({ 3, 9 })
    block.language = "swift"
    block.file, block.relative = "/root/Tests/BillingTests/Prices.swift", "Tests/BillingTests/Prices.swift"
    local found = result.latest(records, block)

    t.eq({ status = "passed", time = 500 }, found)
  end)

  t.it("matches a Vitest title inside its describe block and file", function()
    local read = make_sut(JAVASCRIPT, "javascript", "tests/prices.test.js")
    local result = require("tests.helpers.sticky_layers")("core.test_result")
    local records = {
      { class = "tests/prices.test.js", name = "prices > adds tax", status = "passed", time = 600 },
      { class = "other/prices.test.js", name = "prices > adds tax", status = "failed", time = 700 },
    }

    local block = read({ 3, 7 })
    block.language, block.file, block.relative = "javascript", "/root/tests/prices.test.js", "tests/prices.test.js"
    local found = result.latest(records, block)

    t.eq({ status = "passed", time = 600 }, found)
  end)
end)

make_sut = function(source, language, file)
  local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
  local test_block = require("pantry.sticky-context.read.test_block")
  local text = function(node)
    return vim.treesitter.get_node_text(node, source)
  end
  return function(cursor)
    local row, col = cursor[1] - 1, cursor[2]
    return test_block.at(root:named_descendant_for_range(row, col, row, col), language, file, text)
  end
end

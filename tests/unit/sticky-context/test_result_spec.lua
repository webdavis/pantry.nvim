local t = require("test.testutil")

local make_sut

t.describe("sticky-context test results", function()
  t.it("keeps the newest failure for the right test, even when its lines move", function()
    local find = make_sut()
    local block = {
      name = "test_total",
      groups = { "TestBilling" },
      line = 28,
      language = "python",
      file = "/project/tests/test_billing.py",
      relative = "tests/test_billing.py",
    }
    local records = {
      { file = "tests/test_billing.py", name = "TestBilling::test_total[5]", status = "failed", line = 6, time = 200 },
      { file = "tests/test_billing.py", name = "TestBilling::test_total[5]", status = "passed", line = 28, time = 100 },
      { file = "tests/test_billing.py", name = "TestBilling::test_total[10]", status = "passed", line = 27, time = 300 },
      { file = "tests/test_billing.py", name = "TestRefunds::test_total[5]", status = "passed", line = 28, time = 400 },
      { file = "other/test_billing.py", name = "TestBilling::test_total[5]", status = "passed", line = 28, time = 500 },
    }

    local result = find(records, block)

    t.eq({ status = "failed", time = 200 }, result)
  end)
end)

make_sut = function()
  return require("tests.helpers.sticky_layers")("core.test_result").latest
end

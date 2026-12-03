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
      {
        file = "tests/test_billing.py",
        name = "TestBilling::test_total[10]",
        status = "passed",
        line = 27,
        time = 300,
      },
      { file = "tests/test_billing.py", name = "TestRefunds::test_total[5]", status = "passed", line = 28, time = 400 },
      { file = "other/test_billing.py", name = "TestBilling::test_total[5]", status = "passed", line = 28, time = 500 },
    }

    local result = find(records, block)

    t.eq({ status = "failed", time = 200 }, result)
  end)

  t.it("matches Jest's top-level title padding only in the test's own file", function()
    local find = make_sut()
    local block = {
      name = "adds tax",
      groups = {},
      language = "javascript",
      file = "/project/tests/prices.test.js",
      relative = "tests/prices.test.js",
    }
    local records = {
      { file = "tests/prices.test.js", name = " adds tax", status = "passed", time = 200 },
      { file = "other/prices.test.js", name = " adds tax", status = "failed", time = 300 },
      { class = "adds tax", name = " adds tax", status = "failed", time = 400 },
    }

    local result = find(records, block)

    t.eq({ status = "passed", time = 200 }, result)
  end)
end)

t.describe("sticky-context test labels", function()
  t.it("places an old failure ahead of calm facts and explains that it is stale", function()
    local layer = require("tests.helpers.sticky_layers")
    local facts = layer("core.facts")
    local wording = layer("present.wording")
    local values = { lines = 8, test_result = { status = "failed", time = 100 }, test_code_time = 101 }

    local chosen = facts.choose(values, {})

    t.eq(
      { "test failed (stale)", "warn", "8 lines" },
      { wording.of(chosen[1]), chosen[1].trouble, wording.of(chosen[2]) }
    )
  end)
end)

make_sut = function()
  return require("tests.helpers.sticky_layers")("core.test_result").latest
end

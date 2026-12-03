local t = require("test.testutil")

local REPORT = [=[
<?xml version="1.0"?>
<testsuites><testsuite timestamp="1970-01-02T01:00:00.250+01:00">
  <testcase classname="spec.calc" name="adds > subtracts" file="spec/calc.lua" line="14"/>
  <testcase classname="spec.calc" name="rejects spans" file="spec/calc.lua">
    <system-out><![CDATA[<testcase name="fake"/>]]></system-out>
    <error message="need &#x3bb; &amp; no &#62;"/>
  </testcase>
  <testcase classname="spec.calc" name="not run" file="spec/calc.lua"><skipped/></testcase>
</testsuite></testsuites>
]=]

local make_sut

t.describe("sticky-context JUnit reports", function()
  t.it("keeps each case's identity and outcome, not tags in its output", function()
    local read = make_sut()

    local records = read(REPORT, 1796277900000)

    t.eq({
      {
        file = "spec/calc.lua",
        class = "spec.calc",
        name = "adds > subtracts",
        line = 14,
        status = "passed",
        time = 86400250,
      },
      {
        file = "spec/calc.lua",
        class = "spec.calc",
        name = "rejects spans",
        status = "failed",
        message = "need λ & no >",
        time = 86400250,
      },
      {
        file = "spec/calc.lua",
        class = "spec.calc",
        name = "not run",
        status = "skipped",
        time = 86400250,
      },
    }, records)
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.junit").new({ char = vim.fn.nr2char })
end

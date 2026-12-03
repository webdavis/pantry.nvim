local t = require("test.testutil")

local LOCATION = [[<testcase classname="spec.calc" name="adds > subtracts" file="spec/calc.lua" line="14"/>]]
local OUTCOMES = [[<testsuite>
  <testcase name="pass"/>
  <testcase name="error"><system-out>log</system-out><error/></testcase>
  <testcase name="skip"><skipped/></testcase>
</testsuite>]]
local ENCODED = [[<testcase name="test"><failure message="need &#x3bb; &amp; no &#62;"/></testcase>]]
local TIMESTAMPED = [[<testsuite timestamp="1970-01-02T01:00:00.250+01:00"><testcase name="test"/></testsuite>]]
local LOG = [=[<testsuite><system-out><![CDATA[<testcase name="fake"/>]]></system-out></testsuite>]=]
local ZONELESS = [[<testsuite timestamp="1970-01-02T00:00:00">
  <testcase classname="spec.calc_spec_lua:10" name="adds"/>
  <testcase classname="test_calc" name="test_adds"/>
</testsuite>]]

local make_sut

t.describe("sticky-context JUnit reports", function()
  t.it("keeps the reported test location and title", function()
    local read = make_sut()

    local record = read(LOCATION, 100)[1]

    t.eq(
      { "spec/calc.lua", "spec.calc", "adds > subtracts", 14 },
      { record.file, record.class, record.name, record.line }
    )
  end)

  t.it("keeps the outcome even when another child element comes before it", function()
    local read = make_sut()

    local records = read(OUTCOMES, 100)

    t.eq({ "passed", "failed", "skipped" }, { records[1].status, records[2].status, records[3].status })
  end)

  t.it("decodes character references in a failure message", function()
    local read = make_sut()

    local record = read(ENCODED, 100)[1]

    t.eq("need λ & no >", record.message)
  end)

  t.it("uses the suite's run timestamp and offset", function()
    local read = make_sut()

    local record = read(TIMESTAMPED, 1796277900000)[1]

    t.eq(86400250, record.time)
  end)

  t.it("treats the timestamp as UTC only when the report has Busted's case format", function()
    local read = make_sut()

    local records = read(ZONELESS, 1796277900000)

    t.eq({ 86400000, 1796277900000 }, { records[1].time, records[2].time })
  end)

  t.it("ignores test markup that was only logged", function()
    local read = make_sut()

    local records = read(LOG, 100)

    t.eq({}, records)
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.junit").new({ char = vim.fn.nr2char })
end

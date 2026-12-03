local t = require("test.testutil")

local make_sut

t.describe("sticky-context LCOV", function()
  t.it("counts a measured line once when several records include it", function()
    local read = make_sut()
    local report = [[SF:src/main.py
DA:2,0
DA:3,0
end_of_record
SF:src/main.py
DA:2,2,checksum
end_of_record]]

    local files = read(report)

    t.eq({ [2] = true, [3] = false }, files["src/main.py"])
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.coverage_lcov")
end

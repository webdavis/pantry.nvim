local t = require("test.testutil")
local measure = require("tests.helpers.sticky_layers")("core.coverage")

local make_sut

t.describe("sticky-context go coverage", function()
  t.it("counts statements instead of physical lines and merges repeated blocks", function()
    local read = make_sut()
    local report = [[mode: count
example.org/project/src/main:2.12,6.2 3 1
example.org/project/src/main:2.12,6.2 3 2
example.org/project/src/main:6.3,6.12 1 0
example.org/project/src/main:6.15,6.25 2 1]]

    local files = read(report)
    local result = measure(files["example.org/project/src/main"], { line = 2, last = 6 }, {}, nil, "statements")

    t.eq({ covered = 5, total = 6 }, result)
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.coverage_go")
end

local t = require("test.testutil")

local make_sut

t.describe("sticky-context simplecov coverage", function()
  t.it("skips unmeasured lines and combines commands", function()
    local read = make_sut()
    local report = {
      unit = { coverage = { ["src/main"] = { lines = { [2] = 0, [5] = 1 } } } },
      integration = { coverage = { ["src/main"] = { [2] = 1, [4] = 0 } } },
    }

    local files = read(report)

    t.eq({ [2] = true, [4] = false, [5] = true }, files["src/main"])
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.coverage_simplecov")
end

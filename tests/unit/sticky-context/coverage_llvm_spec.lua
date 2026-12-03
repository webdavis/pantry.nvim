local t = require("test.testutil")

local make_sut

t.describe("sticky-context llvm coverage", function()
  t.it("uses the highest count of regions starting on a line", function()
    local read, report = make_sut({
      { 2, 1, 0, true, true, false },
      { 2, 10, 5, true, true, false },
    })

    local files = read(report)

    t.eq({ [2] = true }, files["src/main"])
  end)

  t.it("leaves an uncounted skip out of coverage", function()
    local read, report = make_sut({
      { 1, 1, 5, true, true, false },
      { 2, 1, 0, false, true, false },
    })

    local files = read(report)

    t.eq({ [1] = true }, files["src/main"])
  end)

  t.it("maps a counted region starting after a skip on the same line", function()
    local read, report = make_sut({
      { 2, 1, 0, false, true, false },
      { 2, 10, 2, true, true, false },
    })

    local files = read(report)

    t.eq({ [2] = true }, files["src/main"])
  end)

  t.it("does not map a line with only a gap continuation", function()
    local read, report = make_sut({ { 2, 1, 9, true, false, true } })

    local files = read(report)

    t.eq({}, files["src/main"])
  end)
end)

make_sut = function(segments)
  local report = {
    data = { { files = { { filename = "src/main", segments = segments } } } },
  }
  return require("pantry.sticky-context.read.coverage_llvm"), report
end

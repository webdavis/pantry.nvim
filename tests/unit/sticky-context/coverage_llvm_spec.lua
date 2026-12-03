local t = require("test.testutil")

local make_sut

t.describe("sticky-context llvm coverage", function()
  t.it("uses counted regions and ignores gap-only and skipped lines", function()
    local read = make_sut()
    local report = {
      data = {
        {
          files = {
            {
              filename = "src/main",
              segments = {
                { 2, 1, 0, true, true, false },
                { 2, 10, 5, true, true, false },
                { 3, 1, 0, false, true, false },
                { 4, 1, 5, true, false, false },
                { 5, 1, 0, false, false, false },
                { 6, 1, 9, true, true, true },
                { 6, 4, 0, false, false, false },
              },
            },
          },
        },
      },
    }

    local files = read(report)

    t.eq({ [2] = true, [5] = true }, files["src/main"])
  end)
end)

make_sut = function()
  return require("pantry.sticky-context.read.coverage_llvm")
end

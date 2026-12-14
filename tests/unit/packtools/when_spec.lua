local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.when")
end

t.describe("packtools when", function()
  t.it("loads late when no when is given", function()
    local when = make_sut()

    local read = when.read(nil)

    t.eq("late", read)
  end)
end)

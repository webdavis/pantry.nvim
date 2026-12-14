local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.sequence")
end

t.describe("keytools sequence", function()
  t.it("splits a sequence into a named key and single letters", function()
    local sequence = make_sut()

    local keys = sequence.split("<Space>gb")

    t.eq({ "<Space>", "g", "b" }, keys)
  end)
end)

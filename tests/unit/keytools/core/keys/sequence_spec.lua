local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.keys.sequence")
end

t.describe("keytools sequence", function()
  t.it("splits a sequence into a named key and single letters", function()
    local sequence = make_sut()

    local keys = sequence.split("<Space>gb")

    t.eq({ "<Space>", "g", "b" }, keys)
  end)

  t.it("keeps a modifier key name whole", function()
    local sequence = make_sut()

    local keys = sequence.split("<C-w>v")

    t.eq({ "<C-w>", "v" }, keys)
  end)

  t.it("treats a < that opens no key name as one key", function()
    local sequence = make_sut()

    local keys = sequence.split("<<Space>a< b")

    t.eq({ "<", "<Space>", "a", "<", " ", "b" }, keys)
  end)

  t.it("gives no keys for an empty sequence", function()
    local sequence = make_sut()

    local keys = sequence.split("")

    t.eq({}, keys)
  end)
end)

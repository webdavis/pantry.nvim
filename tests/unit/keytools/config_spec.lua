local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.config")
end

t.describe("keytools config", function()
  t.it("checks normal, visual and operator-pending mode by default", function()
    local config = make_sut()

    local options = config.resolve(nil)

    t.eq({ modes = { "n", "x", "o" } }, options)
  end)

  t.it("checks only the modes given", function()
    local config = make_sut()

    local options = config.resolve({ modes = { "t" } })

    t.eq({ modes = { "t" } }, options)
  end)
end)

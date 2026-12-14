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

  t.it("rejects modes that are not a list, naming the option", function()
    local config = make_sut()

    local ok, problem = pcall(config.resolve, { modes = "n" })

    t.eq(false, ok)
    t.matches("pantry%.keytools%.modes: expected a list of modes", problem)
  end)
end)

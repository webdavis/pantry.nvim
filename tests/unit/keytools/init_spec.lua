local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools")
end

t.describe("keytools jar", function()
  t.after_each(function()
    make_sut().disable()
  end)

  t.it("is on after setup and off after disable", function()
    local keytools = make_sut()

    keytools.setup({})
    local after_setup = keytools.is_enabled()
    keytools.disable()

    t.eq({ true, false }, { after_setup, keytools.is_enabled() })
  end)

  t.it("changes nothing when an option is bad", function()
    local keytools = make_sut()

    local ok = pcall(keytools.setup, { modes = { "q" } })

    t.eq({ false, false }, { ok, keytools.is_enabled() })
  end)
end)

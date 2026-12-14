local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools")
end

t.describe("packtools jar", function()
  t.after_each(function()
    make_sut().disable()
  end)

  t.it("is on after setup and off after disable", function()
    local packtools = make_sut()

    packtools.setup({})
    local after_setup = packtools.is_enabled()
    packtools.disable()

    t.eq({ true, false }, { after_setup, packtools.is_enabled() })
  end)

  t.it("changes nothing when an option is bad", function()
    local packtools = make_sut()

    local ok = pcall(packtools.setup, {}, { lazy = true })

    t.eq({ false, false }, { ok, packtools.is_enabled() })
  end)
end)

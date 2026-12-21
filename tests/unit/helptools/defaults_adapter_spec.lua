local t = require("test.testutil")

local defaults = require("pantry.helptools.adapters.defaults")

local FAKE = "helptools_fake_config"

t.describe("helptools defaults adapter", function()
  t.after_each(function()
    package.loaded[FAKE], package.preload[FAKE] = nil, nil
  end)

  t.it("reads the defaults a module keeps in one of its fields", function()
    package.preload[FAKE] = function()
      return { default = { fuzzy = { prebuilt = true } } }
    end

    t.eq({ fuzzy = { prebuilt = true } }, defaults.field(FAKE, "default"))
  end)

  t.it("reads the default of each entry of a module's schema", function()
    package.preload[FAKE] = function()
      return { schema = { signs = { type = "table", default = { add = "+" } }, debug = { type = "boolean" } } }
    end

    t.eq({ signs = { add = "+" } }, defaults.schema(FAKE, "schema"))
  end)
end)

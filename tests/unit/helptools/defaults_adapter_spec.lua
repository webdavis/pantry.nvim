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

  t.it("reads the defaults a plugin's setup copies into its config module, in a fresh Neovim", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/lua/fakeplug", "p")
    vim.fn.writefile({
      "local defaults = { view = { hidden = false }, on_open = function() end }",
      "return { setup = function() for k, v in pairs(defaults) do require('fakeplug.config')[k] = v end end }",
    }, dir .. "/lua/fakeplug/init.lua")
    vim.fn.writefile({ "return {}" }, dir .. "/lua/fakeplug/config.lua")

    local rows = defaults.fresh_rows(dir, "fakeplug", "fakeplug.config")

    vim.fn.delete(dir, "rf")
    t.eq({
      { path = "on_open", default = "function", type = "function" },
      { path = "view.hidden", default = false, type = "boolean" },
    }, rows)
  end)
end)

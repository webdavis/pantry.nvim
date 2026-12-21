local t = require("test.testutil")

local defaults = require("pantry.helptools.adapters.defaults")

t.describe("helptools defaults in a fresh Neovim", function()
  t.it("reads the defaults a plugin's setup copies into its config module", function()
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

local t = require("test.testutil")

local config_spot = require("pantry.helptools.core.config_spot")

local files = {
  { path = "/c/other.lua", lines = { "padding = 9" } },
  { path = "/c/oil.lua", lines = { 'require("oil").setup({', "  float = {", "    padding = 4,", "  },", "})" } },
}

t.describe("helptools config spot", function()
  t.it("finds where the owner's config sets the setting for that plugin", function()
    t.eq({ path = "/c/oil.lua", line = 3 }, config_spot(files, "oil.nvim", "float.padding"))
  end)

  t.it("falls back to where the config names the plugin, and to nothing", function()
    t.eq(
      { { path = "/c/oil.lua", line = 1 }, nil },
      { config_spot(files, "oil.nvim", "float.border"), config_spot(files, "flash.nvim", "jump") }
    )
  end)
end)

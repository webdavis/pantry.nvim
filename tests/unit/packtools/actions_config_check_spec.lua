local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

local hook = function() end

t.describe("packtools config check", function()
  t.it("names listed plugins with neither a setup hook nor a setup file", function()
    local actions = make_sut({
      entries = { { name = "oil", setup = hook }, { name = "flash" }, { name = "mini" } },
      setup_files = { "flash" },
    })

    t.eq({ { plugin = "mini", message = "has no setup hook or setup file", info = true } }, actions.config_check())
  end)

  t.it("names setup files for plugins that are not in the list", function()
    local actions = make_sut({ entries = { { name = "oil", setup = hook } }, setup_files = { "oil", "telescope" } })

    t.eq(
      { { plugin = "telescope", message = "has a setup file but is not in the plugin list" } },
      actions.config_check()
    )
  end)

  t.it("reports nothing when the config gives no setup folder", function()
    t.eq({}, make_sut({ entries = { { name = "mini" } } }).config_check())
  end)

  t.it("matches a setup file to a plugin without its nvim and vim prefixes and suffixes, ignoring case", function()
    local actions = make_sut({
      entries = {
        { name = "lualine.nvim" },
        { name = "nvim-treesitter" },
        { name = "vim-Fugitive" },
        { name = "oil.lua" },
      },
      setup_files = { "lualine", "nvim-treesitter", "fugitive", "Oil" },
    })

    t.eq({}, actions.config_check())
  end)

  t.it("counts a dot and a hyphen in a name as the same", function()
    t.eq({}, make_sut({ entries = { { name = "blink.cmp" } }, setup_files = { "blink-cmp" } }).config_check())
  end)

  t.it("gives a setup file that extends a plugin's name with a hyphen to that plugin", function()
    local actions = make_sut({ entries = { { name = "mini.ai" } }, setup_files = { "mini-ai", "mini-ai-labels" } })

    t.eq({}, actions.config_check())
  end)

  t.it("never reports a setup file the config says to ignore", function()
    local actions = make_sut({ entries = {}, setup_files = { "early", "keytools" }, setup_ignore = { "early" } })

    t.eq(
      { { plugin = "keytools", message = "has a setup file but is not in the plugin list" } },
      actions.config_check()
    )
  end)
end)

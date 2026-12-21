local t = require("test.testutil")

local live_commands = require("pantry.helptools.core.live_commands")

local PLUGINS = {
  { plugin = "oil.nvim", dir = "/lazy/oil.nvim" },
  { plugin = "vim-fugitive", dir = "/lazy/vim-fugitive" },
}

t.describe("helptools live commands", function()
  t.it("gives each plugin the commands defined by a file in its folder", function()
    local records = {
      {
        name = "Git",
        desc = "",
        nargs = "?",
        bang = true,
        range = ".",
        file = "/lazy/vim-fugitive/plugin/fugitive.vim",
      },
      {
        name = "Oil",
        desc = "Open oil",
        nargs = "*",
        bang = false,
        file = "/lazy/oil.nvim/lua/oil/init.lua",
        line = 9,
      },
    }

    local found = live_commands(records, PLUGINS)

    t.eq({
      groups = {
        {
          plugin = "oil.nvim",
          rows = {
            {
              name = "Oil",
              desc = "Open oil",
              nargs = "*",
              bang = false,
              range = false,
              buffer = false,
              path = "/lazy/oil.nvim/lua/oil/init.lua",
              line = 9,
              places = { { path = "/lazy/oil.nvim/lua/oil/init.lua", line = 9 } },
            },
          },
        },
        {
          plugin = "vim-fugitive",
          rows = {
            {
              name = "Git",
              nargs = "?",
              bang = true,
              range = ".",
              buffer = false,
              path = "/lazy/vim-fugitive/plugin/fugitive.vim",
              places = { { path = "/lazy/vim-fugitive/plugin/fugitive.vim" } },
            },
          },
        },
      },
      skipped = 0,
    }, found)
  end)

  t.it("skips and counts a command whose defining file is unknown", function()
    local found = live_commands({ { name = "Lost", desc = "", nargs = "0", bang = false } }, PLUGINS)

    t.eq({ 0, 0, 1 }, { #found.groups[1].rows, #found.groups[2].rows, found.skipped })
  end)

  t.it("leaves out a command from no plugin's folder, a folder that only starts alike included", function()
    local records = {
      { name = "Mine", desc = "", nargs = "0", bang = false, file = "/config/plugin/mine.lua" },
      { name = "Extra", desc = "", nargs = "0", bang = false, file = "/lazy/oil.nvim-extra/plugin/x.lua" },
    }

    local found = live_commands(records, PLUGINS)

    t.eq({ 0, 0, 0 }, { #found.groups[1].rows, #found.groups[2].rows, found.skipped })
  end)
end)

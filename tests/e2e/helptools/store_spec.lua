local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools store on disk", function()
  local saved, home

  t.before_each(function()
    saved, home = vim.env.XDG_STATE_HOME, vim.fn.tempname()
    vim.env.XDG_STATE_HOME = home
  end)

  t.after_each(function()
    vim.env.XDG_STATE_HOME = saved
    vim.fn.delete(home, "rf")
  end)

  t.it("keeps pins in a JSON file that a new store reads back, leaving no temporary file", function()
    helptools.store().pin("oil.nvim-options")

    local folder = vim.fs.joinpath(vim.fn.stdpath("state"), "helptools")
    t.eq({ { "oil.nvim-options" }, { "store.json" } }, {
      helptools.store().pins(),
      vim.fn.readdir(folder),
    })
  end)
end)

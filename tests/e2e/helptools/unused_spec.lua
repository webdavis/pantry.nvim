local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools unused commands", function()
  local saved, home

  t.before_each(function()
    saved, home = vim.env.XDG_STATE_HOME, vim.fn.tempname()
    vim.env.XDG_STATE_HOME = home
  end)

  t.after_each(function()
    vim.env.XDG_STATE_HOME = saved
    vim.fn.delete(home, "rf")
  end)

  t.it("leaves out a plugin's command once it is run on the command line", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "counted")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({
      'vim.api.nvim_create_user_command("CountedOne", function() end, {})',
      'vim.api.nvim_create_user_command("CountedTwo", function() end, {})',
    }, dir .. "/plugin/c.lua")
    vim.opt.rtp:append(dir)
    vim.cmd.source(dir .. "/plugin/c.lua")
    helptools.setup()

    vim.api.nvim_feedkeys(":CountedOne\r", "xt", false)
    local unused = helptools.plugin("counted").unused.commands

    vim.api.nvim_clear_autocmds({ group = "pantry.helptools" })
    vim.api.nvim_del_user_command("CountedOne")
    vim.api.nvim_del_user_command("CountedTwo")
    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ "CountedTwo" }, unused)
  end)
end)

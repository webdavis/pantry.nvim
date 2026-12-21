local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools what's new", function()
  require("tests.helpers.helptools_data")()
  local saved, home

  t.before_each(function()
    saved, home = vim.env.XDG_STATE_HOME, vim.fn.tempname()
    vim.env.XDG_STATE_HOME = home
  end)

  t.after_each(function()
    vim.env.XDG_STATE_HOME = saved
    vim.fn.delete(home, "rf")
  end)

  t.it("lists a command that a plugin gained since its page was last built", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "growing")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# growing", "", "A plugin." }, dir .. "/README.md")
    local source = { 'vim.api.nvim_create_user_command("GrowOld", function() end, {})' }
    vim.fn.writefile(source, dir .. "/plugin/g.lua")
    vim.opt.rtp:append(dir)
    helptools.build("growing", dir)
    source[2] = 'vim.api.nvim_create_user_command("GrowNew", function() end, {})'
    vim.fn.writefile(source, dir .. "/plugin/g.lua")
    helptools.build("growing", dir)

    local new = helptools.plugin("growing").new

    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ "GrowNew" }, new.commands)
  end)
end)

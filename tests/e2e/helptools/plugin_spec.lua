local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools plugin data", function()
  t.it("gives one plugin's commands, settings, functions and web addresses", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "webbed")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.mkdir(dir .. "/lua/webbed", "p")
    vim.fn.writefile({ 'vim.api.nvim_create_user_command("Webbed", function() end, {})' }, dir .. "/plugin/w.lua")
    vim.fn.writefile({ "local M = {}", "function M.open() end", "return M" }, dir .. "/lua/webbed/init.lua")
    vim.system({ "git", "init", "-q", dir }):wait()
    vim.system({ "git", "-C", dir, "remote", "add", "origin", "https://github.com/someone/webbed.git" }):wait()
    vim.opt.rtp:append(dir)

    local data = helptools.plugin("webbed")

    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({
      commands = { "Webbed" },
      settings = nil,
      functions = { { name = "open", args = "" } },
      web = {
        repo = "https://github.com/someone/webbed",
        issues = "https://github.com/someone/webbed/issues",
        pulls = "https://github.com/someone/webbed/pulls",
      },
    }, {
      commands = vim.tbl_map(function(command)
        return command.name
      end, data.commands),
      settings = data.settings,
      functions = data.functions,
      web = data.web,
    })
  end)
end)

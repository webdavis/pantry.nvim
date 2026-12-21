local t = require("test.testutil")

local helptools = require("pantry.helptools")

t.describe("helptools build", function()
  t.it("writes a plugin's page into its own help folder and makes its tags known", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "fakeplug")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.fn.writefile({ "# fakeplug", "", "A fake plugin.", "", "## Usage", "", "Use it." }, dir .. "/README.md")
    vim.fn.writefile({ 'vim.api.nvim_create_user_command("Fake", function() end, {})' }, dir .. "/plugin/fake.lua")
    vim.opt.rtp:append(dir)

    local path = helptools.build("fakeplug")

    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({
      vim.fs.joinpath(vim.fn.stdpath("data"), "helptools", "doc", "fakeplug.txt"),
      { "fakeplug-commands", "fakeplug-usage" },
      ":Fake",
    }, {
      path,
      vim.fn.sort(vim.fn.getcompletion("fakeplug-", "help")),
      vim.fn.readfile(path)[#vim.fn.readfile(path) - 2],
    })
  end)
end)

local t = require("test.testutil")

local helptools = require("pantry.helptools")
local ways = require("pantry.helptools.core.defaults_ways")

t.describe("helptools settings with the user's values", function()
  t.it("reads the user's value from the plugin's live config module", function()
    local dir = vim.fs.joinpath(vim.fn.tempname(), "tuned.nvim")
    vim.fn.mkdir(dir .. "/plugin", "p")
    vim.opt.rtp:append(dir)
    ways["tuned.nvim"] = { way = "sections", module = "tuned.config", field = "default", sections = { "view" } }
    package.loaded["tuned.config.view"] = { default = { size = 2 } }
    package.loaded["tuned.config"] = { view = { size = 5 } }
    package.loaded["tuned"] = {}

    local settings = helptools.plugin("tuned.nvim").settings

    ways["tuned.nvim"] = nil
    package.loaded["tuned.config.view"], package.loaded["tuned.config"], package.loaded["tuned"] = nil, nil, nil
    vim.opt.rtp:remove(dir)
    vim.fn.delete(vim.fs.dirname(dir), "rf")
    t.eq({ { path = "view.size", default = 2, type = "number", yours = 5 } }, settings)
  end)
end)

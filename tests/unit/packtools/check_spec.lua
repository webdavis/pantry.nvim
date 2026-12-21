local t = require("test.testutil")
local check = require("pantry.packtools.core.check")

local modules = { oil = { "oil" }, plenary = { "plenary", "luassert" }, nui = { "nui" } }

t.describe("packtools check dependency finder", function()
  t.it("names the plugin whose top module the missing module lives in", function()
    local stderr = "E5113: lua/oil.lua:1: module 'plenary.async' not found:\n\tno field package.preload"

    t.eq("plenary", check.provider(stderr, modules, { oil = true }))
  end)
end)

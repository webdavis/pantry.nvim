local t = require("test.testutil")
local locals = require("pantry.packtools.core.locals")

local oil = { src = "https://github.com/stevearc/oil.nvim", version = "v2", when = "startup", setup = true }

local exists = function(path)
  return path == "/code/oil"
end

t.describe("packtools local copies", function()
  t.it("loads a plugin from its local folder under the same name, keeping how it loads", function()
    local plugins = locals.apply({ oil }, { ["oil.nvim"] = "/code/oil" }, exists)

    t.eq({ { dir = "/code/oil", name = "oil.nvim", when = "startup", setup = true } }, plugins)
  end)
end)

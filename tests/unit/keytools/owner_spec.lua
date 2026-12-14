local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.owner")
end

local roots = {
  plugins = { "/x/site/pack/core/opt/gitsigns.nvim", "/x/site/pack/core/opt/mini.nvim" },
  config = "/home/me/.config/nvim",
  runtime = "/usr/share/nvim/runtime",
}

t.describe("keytools owner", function()
  t.it("names the plugin whose root folder holds the file", function()
    local owner = make_sut()

    local name = owner.name("/x/site/pack/core/opt/gitsigns.nvim/lua/a.lua", roots)

    t.eq("gitsigns.nvim", name)
  end)
end)

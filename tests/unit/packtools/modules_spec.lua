local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.modules")
end

local listing = {
  { plugin = "flash.nvim", modules = { "flash" } },
  { plugin = "telescope.nvim", modules = { "telescope", "telescope._extensions" } },
}

t.describe("packtools modules", function()
  t.it("names the plugin that holds a module", function()
    local modules = make_sut()
    local index = modules.index(listing)

    local owner = modules.owner(index, "telescope")

    t.eq("telescope.nvim", owner)
  end)
end)

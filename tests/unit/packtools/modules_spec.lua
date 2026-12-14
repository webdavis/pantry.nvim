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

  t.it("names the plugin of a submodule's nearest listed parent", function()
    local modules = make_sut()
    local index = modules.index(listing)

    local owners = { modules.owner(index, "flash.jump.target"), modules.owner(index, "telescope._extensions.fzf") }

    t.eq({ "flash.nvim", "telescope.nvim" }, owners)
  end)
end)

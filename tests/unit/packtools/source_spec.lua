local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.source")
end

t.describe("packtools source", function()
  t.it("reads the short owner/repo form as a GitHub address named after the repo", function()
    local source = make_sut()

    local read = source.read("folke/flash.nvim")

    t.eq({ src = "https://github.com/folke/flash.nvim", name = "flash.nvim" }, read)
  end)

  t.it("keeps a full address and names the plugin without its .git ending", function()
    local source = make_sut()

    local read = source.read("https://codeberg.org/someone/tool.nvim.git")

    t.eq({ src = "https://codeberg.org/someone/tool.nvim.git", name = "tool.nvim" }, read)
  end)

  t.it("names a plugin whose address ends in a slash", function()
    local source = make_sut()

    local read = source.read("https://github.com/folke/flash.nvim/")

    t.eq("flash.nvim", read.name)
  end)
end)

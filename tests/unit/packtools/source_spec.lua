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
end)

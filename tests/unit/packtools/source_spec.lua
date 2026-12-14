local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.source")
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

  t.it("keeps a file address and an absolute path as git sources", function()
    local source = make_sut()

    local results = { source.read("file:///srv/mirror/tool.nvim"), source.read("/srv/mirror/tool.nvim.git") }

    t.eq({
      { src = "file:///srv/mirror/tool.nvim", name = "tool.nvim" },
      { src = "/srv/mirror/tool.nvim.git", name = "tool.nvim" },
    }, results)
  end)

  t.it("gives a problem for text that is neither owner/repo nor an address", function()
    local source = make_sut()

    local results = vim.tbl_map(function(written)
      return { source.read(written) }
    end, { "flash.nvim", "", "a/b/c", "https://" })

    local problem = { nil, "is neither owner/repo nor an address" }
    t.eq({ problem, problem, problem, problem }, results)
  end)
end)

local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.keys.owner")
end

local roots = {
  plugins = {
    "/home/me/.config/nvim",
    "/x/site/pack/core/opt/gitsigns.nvim",
    "/usr/share/nvim/runtime",
    "/usr/share/nvim/runtime/pack/dist/opt/matchit",
  },
  config = "/home/me/.config/nvim",
  runtime = "/usr/share/nvim/runtime",
}

t.describe("keytools owner", function()
  t.it("names the plugin whose root folder holds the file", function()
    local owner = make_sut()

    local name = owner.name("/x/site/pack/core/opt/gitsigns.nvim/lua/a.lua", roots)

    t.eq("gitsigns.nvim", name)
  end)

  t.it("names the plugin with the longest root that holds the file", function()
    local owner = make_sut()
    local nested = { plugins = { "/p/outer.nvim", "/p/outer.nvim/deps/inner.nvim" } }

    local name = owner.name("/p/outer.nvim/deps/inner.nvim/plugin/x.lua", nested)

    t.eq("inner.nvim", name)
  end)

  t.it("names a file under the config folder as config", function()
    local owner = make_sut()

    local name = owner.name("/home/me/.config/nvim/lua/maps.lua", roots)

    t.eq("config", name)
  end)

  t.it("names a file under Neovim's runtime as neovim", function()
    local owner = make_sut()

    local name = owner.name("/usr/share/nvim/runtime/lua/vim/_defaults.lua", roots)

    t.eq("neovim", name)
  end)

  t.it("names no owner for a mapping with no source", function()
    local owner = make_sut()

    local name = owner.name(nil, roots)

    t.eq(nil, name)
  end)

  t.it("names no owner for a file outside every root, even one whose path starts like a root", function()
    local owner = make_sut()

    local name = owner.name("/x/site/pack/core/opt/gitsigns.nvim-old/a.lua", roots)

    t.eq(nil, name)
  end)

  t.it("names Neovim as the owner of a default mapping that has no file", function()
    local owner = make_sut()

    local named =
      owner.named({ { keys = { "Y" }, desc = ":help Y-default" }, { keys = { "Q" }, desc = "Quit" } }, roots)

    t.eq({ "neovim" }, { named[1].owner, named[2].owner })
  end)

  t.it("marks a mapping from a plugin bundled with Neovim, or a default one, as coming from Neovim", function()
    local owner = make_sut()

    local named = owner.named({
      { source = "/usr/share/nvim/runtime/pack/dist/opt/matchit/plugin/matchit.vim" },
      { desc = ":help Y-default" },
      { source = "/x/site/pack/core/opt/gitsigns.nvim/lua/a.lua" },
    }, roots)

    t.eq({ { "matchit", true }, { "neovim", true }, { "gitsigns.nvim" } }, {
      { named[1].owner, named[1].from_neovim },
      { named[2].owner, named[2].from_neovim },
      { named[3].owner, named[3].from_neovim },
    })
  end)

  t.it("counts a mapping that no file set as coming from Neovim, as Neovim's own defaults are", function()
    local owner = make_sut()

    local named = owner.named({ { keys = { "<C-W>", "<C-D>" }, id = "<C-W>d" } }, roots)

    t.eq({ nil, true }, { named[1].owner, named[1].from_neovim })
  end)
end)

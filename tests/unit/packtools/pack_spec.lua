local t = require("test.testutil")

local make_sut = function(failure)
  local seen = { problems = {} }
  local pack = {
    add = function(specs, opts)
      seen.specs, seen.opts = specs, opts
      if failure then
        error(failure)
      end
    end,
  }
  local adapter = require("pantry.packtools.adapters.pack").new(pack)
  return {
    add = function(entries)
      seen.problems = adapter.add(entries)
    end,
  }, seen
end

t.describe("packtools pack", function()
  t.it("adds the plugins with an address to vim.pack without loading them", function()
    local pack, seen = make_sut()

    pack.add({
      { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "v2" },
      { name = "mine", dir = "/code/mine" },
    })

    t.eq({ { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "v2" } }, seen.specs)
    t.eq({ "function", false }, { type(seen.opts.load), seen.opts.confirm })
  end)

  t.it("reports a version that names no branch, tag or commit", function()
    local failure = table.concat({
      "vim.pack:",
      "",
      "`oil`:",
      "pack.lua:828: `no-such-tag` is not a branch/tag/commit. Available:",
      "Tags: v1",
      "Branches: main",
    }, "\n")
    local pack, seen = make_sut(failure)

    pack.add({
      { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "no-such-tag" },
      { name = "flash", src = "https://github.com/folke/flash.nvim" },
    })

    t.eq({
      { plugin = "oil", field = "version", message = "no-such-tag is not a branch, tag or commit" },
    }, seen.problems)
  end)

  t.it("reports each plugin's install failure beside a bad version", function()
    local failure = table.concat({
      "vim.pack:",
      "",
      "`oil`:",
      "pack.lua:828: `no-such-tag` is not a branch/tag/commit. Available:",
      "Tags: v1",
      "",
      "`ghost`:",
      "...share/nvim/runtime/lua/vim/pack.lua:251: fatal: repository 'https://github.com/nobody/ghost' not found",
    }, "\n")
    local pack, seen = make_sut(failure)

    pack.add({
      { name = "oil", src = "https://github.com/stevearc/oil.nvim", version = "no-such-tag" },
      { name = "ghost", src = "https://github.com/nobody/ghost" },
    })

    t.eq({
      { plugin = "oil", field = "version", message = "no-such-tag is not a branch, tag or commit" },
      {
        plugin = "ghost",
        field = "install",
        message = "fatal: repository 'https://github.com/nobody/ghost' not found",
      },
    }, seen.problems)
  end)

  t.it("reports any other install failure as it came", function()
    local pack, seen = make_sut("vim.pack: git is not installed")

    pack.add({ { name = "oil", src = "https://github.com/stevearc/oil.nvim" } })

    t.eq({ { plugin = "vim.pack", field = "install", message = "vim.pack: git is not installed" } }, seen.problems)
  end)

  t.it("leaves vim.pack alone when every plugin is a local folder", function()
    local pack, seen = make_sut()

    pack.add({ { name = "mine", dir = "/code/mine" } })

    t.eq(nil, seen.specs)
  end)
end)

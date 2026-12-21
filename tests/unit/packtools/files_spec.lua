local t = require("test.testutil")

local files = require("pantry.packtools.adapters.files")

t.describe("packtools files", function()
  t.it("tells whether a plugin's folder holds a path", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/lua/oil", "p")

    local entry = { name = "oil", dir = dir }

    t.eq({ true, false }, { files.holds(entry, "lua/oil/"), files.holds(entry, "lua/oil.lua") })
  end)

  t.it("tells a folder that exists from one that does not", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")

    t.eq({ true, false }, { files.exists(dir), files.exists(dir .. "-gone") })
  end)

  t.it("tells which plugins are on the path already, by pack folder or by local folder", function()
    local before = vim.o.runtimepath
    t.finally(function()
      vim.o.runtimepath = before
    end)
    vim.opt.runtimepath:append({ "/data/site/pack/core/opt/pantry.nvim", "/code/mine/" })

    local early = files.on_path({ { name = "pantry.nvim" }, { name = "mine", dir = "/code/mine" }, { name = "oil" } })

    t.eq({ ["pantry.nvim"] = true, mine = true }, early)
  end)

  t.it("finds the folders of many pack plugins with one search of the pack path", function()
    local site = vim.fn.tempname()
    vim.fn.mkdir(site .. "/pack/core/opt/first", "p")
    vim.fn.mkdir(site .. "/pack/core/opt/second", "p")
    local packpath, globpath = vim.o.packpath, vim.fn.globpath
    local searches = 0
    t.finally(function()
      vim.o.packpath, vim.fn.globpath = packpath, globpath
    end)
    vim.o.packpath = site
    vim.fn.globpath = function(...)
      searches = searches + 1
      return globpath(...)
    end

    local found = { files.root({ name = "first" }), files.root({ name = "second" }) }

    t.eq({ { site .. "/pack/core/opt/first", site .. "/pack/core/opt/second" }, 1 }, { found, searches })
  end)

  t.it("finds a pack plugin installed after an earlier search", function()
    local site = vim.fn.tempname()
    vim.fn.mkdir(site .. "/pack/core/opt/early", "p")
    local packpath = vim.o.packpath
    t.finally(function()
      vim.o.packpath = packpath
    end)
    vim.o.packpath = site
    files.root({ name = "early" })
    vim.fn.mkdir(site .. "/pack/core/opt/late", "p")

    t.eq(site .. "/pack/core/opt/late", files.root({ name = "late" }))
  end)
end)

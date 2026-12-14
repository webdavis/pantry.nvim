local t = require("test.testutil")

local files = require("pantry.packtools.adapters.files")

t.describe("packtools files", function()
  t.it("lists the Lua modules each plugin's folder holds", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/lua/oil/actions", "p")
    vim.fn.writefile({}, dir .. "/lua/oil/init.lua")
    vim.fn.writefile({}, dir .. "/lua/oil/actions/open.lua")

    local listing = files.listing({ { name = "oil", dir = dir } })

    table.sort(listing[1].modules)
    t.eq({ { plugin = "oil", modules = { "oil", "oil.actions.open" } } }, listing)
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
end)

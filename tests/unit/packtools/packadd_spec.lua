local t = require("test.testutil")

local packadd = require("pantry.packtools.adapters.packadd")

local plugin_in = function(root, name)
  vim.fn.mkdir(root .. "/plugin", "p")
  vim.fn.writefile({ "vim.g.packadd_seen = '" .. name .. "'" }, root .. "/plugin/" .. name .. ".lua")
end

t.describe("packtools packadd", function()
  t.after_each(function()
    vim.g.packadd_seen = nil
  end)

  t.it("sources an installed plugin's files", function()
    local pack = vim.fn.tempname()
    plugin_in(pack .. "/pack/core/opt/installed", "installed")
    vim.opt.packpath:prepend(pack)

    packadd.load({ name = "installed", src = "https://example.com/installed" })

    t.eq("installed", vim.g.packadd_seen)
  end)

  t.it("puts a local folder on the path and sources its files", function()
    local dir = vim.fn.tempname()
    plugin_in(dir, "local")

    packadd.load({ name = "local", dir = dir })

    t.eq("local", vim.g.packadd_seen)
    t.eq(true, vim.tbl_contains(vim.opt.runtimepath:get(), dir))
  end)
end)

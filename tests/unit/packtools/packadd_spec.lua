local t = require("test.testutil")

local packadd = require("pantry.packtools.adapters.packadd")

local plugin_in = function(root, name)
  vim.fn.mkdir(root .. "/plugin", "p")
  vim.fn.writefile({ "vim.g.packadd_seen = '" .. name .. "'" }, root .. "/plugin/" .. name .. ".lua")
end

t.describe("packtools packadd", function()
  local packpath, runtimepath

  t.before_each(function()
    packpath, runtimepath = vim.o.packpath, vim.o.runtimepath
  end)

  t.after_each(function()
    vim.g.packadd_seen = nil
    vim.o.packpath, vim.o.runtimepath = packpath, runtimepath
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

  t.it("sources the after/plugin files a late load would skip, and leaves ftdetect to registration", function()
    local pack = vim.fn.tempname()
    local root = pack .. "/pack/core/opt/latecomer"
    vim.fn.mkdir(root .. "/after/plugin", "p")
    vim.fn.mkdir(root .. "/ftdetect", "p")
    vim.fn.writefile({ "vim.g.packadd_after = true" }, root .. "/after/plugin/late.lua")
    vim.fn.writefile({ "vim.g.packadd_ftdetect = true" }, root .. "/ftdetect/late.lua")
    vim.opt.packpath:prepend(pack)
    t.finally(function()
      vim.g.packadd_after = nil
      vim.g.packadd_ftdetect = nil
    end)

    packadd.load({ name = "latecomer", src = "https://example.com/latecomer" })

    t.eq({ true, nil }, { vim.g.packadd_after, vim.g.packadd_ftdetect })
  end)

  t.it("sources a plugin's ftdetect files inside the filetypedetect group", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/ftdetect", "p")
    vim.fn.writefile({ "autocmd BufRead,BufNewFile *.packtoolsft setfiletype packtoolsft" }, dir .. "/ftdetect/ft.vim")
    t.finally(function()
      vim.api.nvim_clear_autocmds({ group = "filetypedetect", pattern = "*.packtoolsft" })
    end)

    packadd.detect({ name = "detector", dir = dir, when = "late" })

    t.eq(2, #vim.api.nvim_get_autocmds({ group = "filetypedetect", pattern = "*.packtoolsft" }))
  end)
end)

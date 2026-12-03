local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local neovim_watches_files = function()
  n.api.nvim_create_augroup("nvim.autoread", {})
end

local watches = function()
  return n.exec_lua([[return require("pantry.autoreload.native").watches(vim.api.nvim_get_current_buf())]])
end

t.describe("autoreload native", function()
  Helpers.new_child()

  t.it("Neovim's own file watching is found by its autocmd group", function()
    n.exec_lua([[pcall(vim.api.nvim_del_augroup_by_name, "nvim.autoread")]])
    local before = watches()
    neovim_watches_files()
    eq({ false, true }, { before, watches() })
  end)

  t.it("a buffer with autoread off is not one Neovim watches", function()
    neovim_watches_files()
    n.api.nvim_set_option_value("autoread", false, { buf = 0 })
    eq(false, watches())
  end)

  t.it("no buffer is one Neovim watches when autoread is off everywhere", function()
    neovim_watches_files()
    n.api.nvim_set_option_value("autoread", false, { scope = "global" })
    eq(false, watches())
  end)
end)

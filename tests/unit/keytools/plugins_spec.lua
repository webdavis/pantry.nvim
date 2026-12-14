local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.plugins")
end

t.describe("keytools plugins adapter", function()
  t.it("gives the runtime paths as plugin roots, the config folder and Neovim's runtime", function()
    local plugins = make_sut()

    local roots = plugins.roots()

    t.eq({
      plugins = vim.api.nvim_list_runtime_paths(),
      config = vim.fn.stdpath("config"),
      runtime = vim.env.VIMRUNTIME,
    }, roots)
  end)
end)

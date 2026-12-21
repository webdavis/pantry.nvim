local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
local repos = %q
require("pantry.packtools").setup({
  plugins = {
    { src = repos .. "/before", when = "startup" },
    nil,
    { src = repos .. "/beyond", when = "startup" },
  },
})
]]

local nvim = function(home, command)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+" .. command, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

t.describe("packtools plugin list with a gap", function()
  local home

  t.before_each(function()
    home = repos.home()
    for _, name in ipairs({ "before", "beyond" }) do
      repos.repository(home, name, { ["plugin/" .. name .. ".lua"] = { ("vim.g.%s_loaded = true"):format(name) } })
    end
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), home .. "/repos"), "\n"), home .. "/init.lua")
    nvim(home, "lua require('pantry.packtools').json('restore')")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads every entry after a nil gap and cleans none of them away", function()
    local loaded =
      nvim(home, "lua io.stdout:write(tostring(vim.g.before_loaded) .. ' ' .. tostring(vim.g.beyond_loaded))")
    local cleaned = nvim(home, "lua require('pantry.packtools').json('clean')")

    t.eq({ "true true", "[]\n", 1 }, {
      loaded.stdout,
      cleaned.stdout,
      vim.fn.isdirectory(home .. "/data/nvim/site/pack/core/opt/beyond"),
    })
  end)
end)

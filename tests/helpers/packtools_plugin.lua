local t = require("test.testutil")

local made = 0

local plugin = function()
  made = made + 1
  local name = "packtools_fake_" .. made
  local packpath, runtimepath = vim.o.packpath, vim.o.runtimepath
  t.finally(function()
    vim.g[name] = nil
    package.loaded[name] = nil
    vim.o.packpath, vim.o.runtimepath = packpath, runtimepath
  end)
  local dir = vim.fn.tempname() .. "/" .. name
  vim.fn.mkdir(dir .. "/plugin", "p")
  vim.fn.mkdir(dir .. "/lua", "p")
  vim.fn.writefile({ ("vim.g.%s = true"):format(name) }, dir .. "/plugin/" .. name .. ".lua")
  vim.fn.writefile({ "return 'awake'" }, dir .. "/lua/" .. name .. ".lua")
  return dir, name
end

return plugin

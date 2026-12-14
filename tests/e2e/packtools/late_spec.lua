local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local init = function(home)
  local plugins = {}
  for at = 1, 10 do
    vim.fn.mkdir(home .. "/p" .. at, "p")
    plugins[at] = ("{ dir = %q, setup = function() vim.uv.sleep(100) end },"):format(home .. "/p" .. at)
  end
  vim.fn.writefile({
    ("vim.opt.runtimepath:prepend(%q)"):format(vim.fn.getcwd()),
    "vim.api.nvim_create_autocmd('SafeState', { once = true, callback = function()",
    ("  vim.fn.writefile({}, %q)"):format(home .. "/painted"),
    "end })",
    "vim.keymap.set('n', ',k', function()",
    "  local loaded = #require('pantry.packtools').actions().times()",
    ("  vim.fn.writefile({ tostring(loaded) }, %q)"):format(home .. "/handled"),
    "  vim.cmd('qa!')",
    "end)",
    "require('pantry.packtools').setup({ plugins = { " .. table.concat(plugins, " ") .. " } })",
  }, home .. "/init.lua")
end

local exists = function(path)
  return function()
    return vim.uv.fs_stat(path) ~= nil
  end
end

t.describe("packtools late plugins on a screen", function()
  t.it("handles a key typed while the late plugins load before it loads the rest", function()
    local home = repos.home()
    t.finally(function()
      vim.fn.delete(home, "rf")
    end)
    init(home)
    local job = vim.fn.jobstart(
      { vim.v.progpath, "--clean", "--cmd", "set background=dark", "-u", home .. "/init.lua" },
      { pty = true, width = 80, height = 24, env = repos.xdg(home) }
    )
    t.finally(function()
      vim.fn.jobstop(job)
    end)
    vim.wait(10000, exists(home .. "/painted"), 2)
    vim.wait(150)

    vim.fn.chansend(job, ",k")

    vim.wait(10000, exists(home .. "/handled"), 10)
    t.eq(true, tonumber(vim.fn.readfile(home .. "/handled")[1]) <= 3)
  end)
end)

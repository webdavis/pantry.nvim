local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

-- Each late plugin takes until the key is handled, or two seconds, so the key arrives during the batch however
-- slowly the machine runs, and a batch that blocked input would load all ten first.
local init = function(home)
  local slow = ("function() local stop = vim.uv.hrtime() + 2e9 while not vim.uv.fs_stat(%q) and"):format(
    home .. "/handled"
  ) .. " vim.uv.hrtime() < stop do vim.uv.sleep(10) end end"
  local plugins = {}
  for at = 1, 10 do
    vim.fn.mkdir(home .. "/p" .. at, "p")
    plugins[at] = ("{ dir = %q, setup = %s },"):format(home .. "/p" .. at, slow)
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
    vim.wait(60000, exists(home .. "/painted"), 10)

    vim.fn.chansend(job, ",k")

    vim.wait(60000, function()
      return exists(home .. "/handled")() and vim.fn.readfile(home .. "/handled")[1] ~= nil
    end, 10)
    t.eq(true, tonumber(vim.fn.readfile(home .. "/handled")[1]) < 10)
  end)
end)

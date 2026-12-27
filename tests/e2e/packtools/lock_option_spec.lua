local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
if vim.fn.exists("+packlockfile") == 1 then
  vim.o.packlockfile = %q
end
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ plugins = { { src = %q, when = "startup" } } })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

local lock_path = function(home)
  if vim.fn.exists("+packlockfile") == 1 then
    return home .. "/elsewhere/pack-lock.json"
  end
  return home .. "/config/nvim/nvim-pack-lock.json"
end

local read_lock = function(home)
  return vim.json.decode(table.concat(vim.fn.readfile(lock_path(home)), "\n"))
end

t.describe("packtools and the 'packlockfile' option", function()
  local home, repo

  t.before_each(function()
    home = repos.home()
    repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local init = config:format(home .. "/elsewhere/pack-lock.json", vim.fn.getcwd(), repo)
    vim.fn.writefile(vim.split(init, "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("undo returns the lock file the option names to the revision before the last update", function()
    local old = repos.git(repo, "rev-parse", "HEAD")
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "newer")
    nvim(home, "require('pantry.packtools').actions().update()")

    local undone = nvim(home, "require('pantry.packtools').json('undo', 'first')")

    local default = vim.fn.filereadable(home .. "/config/nvim/nvim-pack-lock.json")
    t.eq({ 0, old, old, vim.fn.exists("+packlockfile") == 1 and 0 or 1 }, {
      undone.code,
      repos.git(home .. "/data/nvim/site/pack/core/opt/first", "rev-parse", "HEAD"),
      read_lock(home).plugins.first.rev,
      default,
    })
  end)

  t.it("health reads the address a plugin installs from out of the lock file the option names", function()
    local moved = repos.repository(home .. "/moved", "first", { ["plugin/first.lua"] = { "" } })
    local init = config:format(home .. "/elsewhere/pack-lock.json", vim.fn.getcwd(), moved)
    vim.fn.writefile(vim.split(init, "\n"), home .. "/init.lua")

    local health = nvim(home, "require('pantry.packtools').json('health')")

    t.eq(true, health.stdout:find(("installs from %s, as the lock file says"):format(repo), 1, true) ~= nil)
  end)
end)

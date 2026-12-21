local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ plugins = { { src = %q, when = "startup" } } })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

t.describe("packtools undo through vim.pack", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("returns a plugin and its lock file to the revision before the last update", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local old = repos.git(repo, "rev-parse", "HEAD")
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "newer")
    local new = repos.git(repo, "rev-parse", "HEAD")
    nvim(home, "require('pantry.packtools').actions().update()")

    local undone = nvim(home, "io.stdout:write(vim.json.encode(require('pantry.packtools').actions().undo('first')))")

    local lock = vim.json.decode(table.concat(vim.fn.readfile(home .. "/config/nvim/nvim-pack-lock.json"), "\n"))
    t.eq({ { { plugin = "first", from = new, to = old, restart = true } }, old, old }, {
      vim.json.decode(undone.stdout),
      repos.git(home .. "/data/nvim/site/pack/core/opt/first", "rev-parse", "HEAD"),
      lock.plugins.first.rev,
    })
  end)
end)

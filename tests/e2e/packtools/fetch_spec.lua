local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local setup = function(plugins)
  n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], plugins)
end

local lock_to = function(home, name, rev)
  local path = home .. "/config/nvim/nvim-pack-lock.json"
  local lock = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  lock.plugins[name].rev = rev
  vim.fn.writefile({ vim.json.encode(lock) }, path)
end

t.describe("packtools restore of a lock revision never fetched", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("fetches that plugin and moves it to the lock revision when git cannot fetch it lazily", function()
    local repo = repos.repository(home, "pulled", { ["plugin/pulled.lua"] = { "" } })
    local first = repos.git(repo, "rev-parse", "HEAD")
    setup({ repo })
    local clone = home .. "/data/nvim/site/pack/core/opt/pulled"
    repos.git(clone, "config", "--unset", "remote.origin.promisor")
    repos.git(clone, "config", "--unset", "remote.origin.partialclonefilter")
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "newer")
    local newer = repos.git(repo, "rev-parse", "HEAD")
    lock_to(home, "pulled", newer)
    repos.start(home)
    setup({ repo })

    local rows = n.exec_lua([[return require("pantry.packtools").actions().restore()]])

    t.eq({ { { plugin = "pulled", from = first, to = newer } }, newer }, {
      rows,
      repos.git(home .. "/data/nvim/site/pack/core/opt/pulled", "rev-parse", "HEAD"),
    })
  end)
end)

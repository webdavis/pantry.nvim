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

t.describe("packtools pending from the command line", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("lists a plugin's new commits and flags the breaking ones without changing the plugin", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    local installed = repos.git(repo, "rev-parse", "HEAD")
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "feat: new", "-m", "BREAKING CHANGE: setup() is gone")
    local footer = repos.git(repo, "rev-parse", "HEAD")
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "fix: small")
    local small = repos.git(repo, "rev-parse", "HEAD")

    local pending = nvim(home, "require('pantry.packtools').json('pending')")

    t.eq({
      0,
      {
        {
          plugin = "first",
          commits = 2,
          breaking = true,
          breaking_commits = { { rev = footer, subject = "feat: new" } },
          log = { { rev = small, subject = "fix: small" }, { rev = footer, subject = "feat: new" } },
        },
      },
      installed,
    }, {
      pending.code,
      vim.json.decode(pending.stdout),
      repos.git(home .. "/data/nvim/site/pack/core/opt/first", "rev-parse", "HEAD"),
    })
  end)
end)

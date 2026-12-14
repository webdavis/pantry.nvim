local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local setup = function(plugins)
  n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], plugins)
end

local settled_builds = function()
  return n.exec_lua([[
    local actions = require("pantry.packtools").actions()
    vim.wait(120000, function()
      return not vim.iter(actions.builds()):any(function(row) return row.state == "running" end)
    end)
    return vim.tbl_map(function(row) return { row.plugin, row.state } end, actions.builds())
  ]])
end

t.describe("packtools build steps through the real vim.pack", function()
  local home, plugins

  t.before_each(function()
    home = repos.home()
    local repo = repos.repository(home, "built", { ["plugin/built.lua"] = { "vim.g.built = true" } })
    plugins = { { src = repo, build = { "sh", "-c", "pwd >> " .. home .. "/builds.txt" } } }
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("runs a plugin's build once in its folder when vim.pack installs it", function()
    setup(plugins)

    t.eq({ { { "built", "done" } }, { home .. "/data/nvim/site/pack/core/opt/built" } }, {
      settled_builds(),
      vim.fn.readfile(home .. "/builds.txt"),
    })
  end)

  t.it("runs no build when the plugin is already installed", function()
    setup(plugins)
    settled_builds()
    repos.start(home)

    setup(plugins)

    t.eq({ {}, 1 }, { settled_builds(), #vim.fn.readfile(home .. "/builds.txt") })
  end)
end)

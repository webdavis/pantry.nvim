local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local setup = function(plugins)
  n.exec_lua([[require("pantry.packtools").setup({ plugins = ... })]], plugins)
end

local never = { event = "User", pattern = "PacktoolsNever" }

t.describe("packtools loading on demand through the real vim.pack", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads a waiting plugin when asked by name", function()
    local repo = repos.repository(home, "asked", { ["plugin/asked.lua"] = { "vim.g.asked = true" } })
    setup({ { src = repo, when = never } })

    n.exec_lua([[require("pantry.packtools").load("asked")]])

    t.eq(
      { true, "asked" },
      n.exec_lua([[
      return { vim.g.asked, require("pantry.packtools").actions().times()[1].why }
    ]])
    )
  end)
end)

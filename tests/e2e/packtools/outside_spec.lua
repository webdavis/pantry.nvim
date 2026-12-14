local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local counted = function(name)
  return { ("vim.g.sourced = vim.list_extend(vim.g.sourced or {}, { %q })"):format(name) }
end

t.describe("packtools with a plugin vim.pack added before setup", function()
  local home, pantry, other

  t.before_each(function()
    home = repos.home()
    pantry = repos.repository(home, "pantry", { ["plugin/pantry.lua"] = counted("pantry") })
    other = repos.repository(home, "other", { ["plugin/other.lua"] = counted("other") })
    repos.start(home)
    n.exec_lua("vim.pack.add({ ... }, { confirm = false })", pantry)
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("lists it as outside, flags nothing for it and never deletes it", function()
    n.exec_lua([[require("pantry.packtools").setup({ plugins = { { src = ..., when = "startup" } } })]], other)

    local seen = n.exec_lua([[
      local actions = require("pantry.packtools").actions()
      local states = {}
      for _, row in ipairs(actions.list()) do
        states[row.name] = row.state
      end
      return { states, actions.health(), actions.delete() }
    ]])

    t.eq({ { { pantry = "outside", other = "installed" }, {}, {} }, 1 }, {
      seen,
      vim.fn.isdirectory(home .. "/data/nvim/site/pack/core/opt/pantry"),
    })
  end)

  t.it("sources a listed plugin added before setup only once", function()
    n.exec_lua(
      [[require("pantry.packtools").setup({ plugins = { { src = ..., when = "startup" }, (select(2, ...)) } })]],
      pantry,
      other
    )

    t.eq({ "pantry", "other" }, n.exec_lua("return vim.g.sourced"))
  end)
end)

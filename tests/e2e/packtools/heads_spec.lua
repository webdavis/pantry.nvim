local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local heads = require("pantry.packtools.adapters.heads")

t.describe("packtools heads of plugin folders", function()
  local home

  t.before_each(function()
    home = repos.home()
  end)

  t.after_each(function()
    vim.uv.os_unsetenv("GIT_DIR")
    vim.fn.delete(home, "rf")
  end)

  t.it("reads each folder's own HEAD when GIT_DIR names another repository", function()
    local plugin = repos.repository(home, "plugin", { ["plugin/a.lua"] = { "" } })
    local other = repos.repository(home, "other", { ["b.lua"] = { "" } })
    vim.uv.os_setenv("GIT_DIR", other .. "/.git")

    t.eq({ [plugin] = repos.git(plugin, "--git-dir=" .. plugin .. "/.git", "rev-parse", "HEAD") }, heads({ plugin }))
  end)

  t.it("gives no HEAD for a folder that is not a checkout inside one that is", function()
    local parent = repos.repository(home, "parent", { ["plain/a.lua"] = { "" } })

    t.eq({}, heads({ parent .. "/plain" }))
  end)
end)

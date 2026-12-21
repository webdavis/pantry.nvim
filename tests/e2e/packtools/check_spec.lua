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

t.describe("packtools check after update", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("loads a moved plugin alone and offers to undo an update whose module throws", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["lua/first.lua"] = { "return {}" } })
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    local fine = nvim(home, "require('pantry.packtools').json('check', 'first')")
    vim.fn.writefile({ "error('first is broken')" }, repo .. "/lua/first.lua")
    repos.git(repo, "commit", "-q", "-am", "break")

    local updated = nvim(home, "io.stdout:write(vim.json.encode(require('pantry.packtools').actions().update()))")

    local rows = vim.json.decode(updated.stdout)
    t.eq({ '[{"plugin":"first"}]\n', "first", true, true }, {
      fine.stdout,
      rows[2].plugin,
      rows[2].undo,
      rows[2].message:find("first is broken", 1, true) ~= nil,
    })
  end)

  t.it("adds a listed plugin that provides a missing module and then finds the plugin fine", function()
    home = repos.home()
    local dep = repos.repository(home, "dep", { ["lua/dep/init.lua"] = { "return {}" } })
    local repo = repos.repository(home, "first", { ["lua/first.lua"] = { "return require('dep')" } })
    local both = config:format(vim.fn.getcwd(), repo):gsub("} } }%)", ("} , { src = %q } } })"):format(dep))
    vim.fn.writefile(vim.split(both, "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")

    t.eq('[{"plugin":"first"}]\n', nvim(home, "require('pantry.packtools').json('check', 'first')").stdout)
  end)
end)

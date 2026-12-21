local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ plugins = { { src = %q, when = "startup" } } })
]]

local in_a_coroutine = [[
local co = coroutine.create(function() _G.rows = require('pantry.packtools').actions().pending() end)
coroutine.resume(co)
local status = coroutine.status(co)
vim.wait(10000, function() return _G.rows ~= nil end)
io.stdout:write(vim.json.encode({ status, _G.rows }))
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

t.describe("packtools pending in a coroutine", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("lets Neovim go on while it fetches and gives the new commits when the fetch ends", function()
    home = repos.home()
    local repo = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), repo), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    repos.git(repo, "commit", "-q", "--allow-empty", "-m", "fix: small")
    local small = repos.git(repo, "rev-parse", "HEAD")

    local done = nvim(home, in_a_coroutine:gsub("\n", " "))

    t.eq(
      { "suspended", { { plugin = "first", commits = 1, log = { { rev = small, subject = "fix: small" } } } } },
      vim.json.decode(done.stdout)
    )
  end)
end)

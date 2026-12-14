local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
local repos = %q
local later = { event = "User", pattern = "Later" }
require("pantry.packtools").setup({ plugins = {
  { src = repos .. "/first", when = "startup" },
  { src = repos .. "/second", when = later },
  { src = repos .. "/third", when = later, build = { "sh", "-c", "echo built >> %s/builds.txt" } },
} })
]]

local nvim = function(home, command)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+" .. command, "+qa" }
  local done = vim.system(argv, { env = repos.xdg(home), text = true }):wait()
  return { code = done.code, stdout = done.stdout }
end

local plugin = function(home, name)
  local sourced = ("vim.g.sourced = vim.list_extend(vim.g.sourced or {}, { %q })"):format(name)
  return repos.repository(home, name, { ["plugin/" .. name .. ".lua"] = { sourced } })
end

t.describe("packtools restore from the command line", function()
  local home, locked

  t.before_each(function()
    home = repos.home()
    locked = {}
    for _, name in ipairs({ "first", "second", "third" }) do
      locked[name] = repos.git(plugin(home, name), "rev-parse", "HEAD")
    end
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), home .. "/repos", home), "\n"), home .. "/init.lua")
    nvim(home, "lua require('pantry.packtools').json('restore')")
    for _, name in ipairs({ "first", "second", "third" }) do
      repos.git(home .. "/repos/" .. name, "commit", "-q", "--allow-empty", "-m", "newer")
    end
    vim.fn.delete(home .. "/data", "rf")
    vim.fn.delete(home .. "/builds.txt")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("installs every plugin at the lock file's revision into a fresh folder and runs its build once", function()
    local restored = nvim(home, "lua require('pantry.packtools').json('restore')")

    local revisions = {}
    for _, name in ipairs({ "first", "second", "third" }) do
      revisions[name] = repos.git(home .. "/data/nvim/site/pack/core/opt/" .. name, "rev-parse", "HEAD")
    end
    t.eq({ 0, '[{"build":"done","plugin":"third"}]\n', locked, { "built" } }, {
      restored.code,
      restored.stdout,
      revisions,
      vim.fn.readfile(home .. "/builds.txt"),
    })
  end)

  t.it("runs no build at a second start and sources only the startup plugin", function()
    nvim(home, "lua require('pantry.packtools').json('restore')")

    local second = nvim(home, "lua io.stdout:write(vim.json.encode(vim.g.sourced))")

    t.eq({ '["first"]', { "built" } }, { second.stdout, vim.fn.readfile(home .. "/builds.txt") })
  end)

  t.it("exits with failure when a plugin cannot be installed", function()
    vim.fn.delete(home .. "/repos/second", "rf")

    local restored = nvim(home, "lua require('pantry.packtools').json('restore')")

    t.eq(
      { 1, true },
      { restored.code, restored.stdout:find('"message":"is not installed","plugin":"second"', 1, true) ~= nil }
    )
  end)
end)

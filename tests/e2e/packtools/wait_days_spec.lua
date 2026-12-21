local t = require("test.testutil")
local repos = require("tests.helpers.packtools_repos")

local config = [[
vim.opt.runtimepath:prepend(%q)
require("pantry.packtools").setup({ wait_days = 3, plugins = {
  { src = %q, when = "startup" },
  { src = %q, when = "startup" },
} })
]]

local nvim = function(home, lua)
  local argv = { vim.v.progpath, "--headless", "-u", home .. "/init.lua", "+lua " .. lua, "+qa" }
  return vim.system(argv, { env = repos.xdg(home), text = true }):wait()
end

local commit = function(repo, days_ago)
  local date = ("@%d +0000"):format(os.time() - days_ago * 86400)
  local env = vim.tbl_extend("force", repos.env, { GIT_COMMITTER_DATE = date, GIT_AUTHOR_DATE = date })
  local args = { "git", "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "c" }
  assert(vim.system(args, { cwd = repo, env = env }):wait().code == 0)
  return repos.git(repo, "rev-parse", "HEAD")
end

t.describe("packtools update with wait days", function()
  local home

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("moves a plugin to its newest commit old enough and leaves one whose commits are too young", function()
    home = repos.home()
    local first = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local second = repos.repository(home, "second", { ["plugin/second.lua"] = { "" } })
    vim.fn.writefile(vim.split(config:format(vim.fn.getcwd(), first, second), "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    local old_enough = commit(first, 10)
    commit(first, 1)
    local before = repos.git(second, "rev-parse", "HEAD")
    commit(second, 1)

    local updated = nvim(home, "io.stdout:write(vim.json.encode(require('pantry.packtools').actions().update()))")

    local opt = home .. "/data/nvim/site/pack/core/opt/"
    t.eq({
      { plugin = "first", to = old_enough },
      { plugin = "second", message = "1 new commit, the first qualifies in 2 days" },
      old_enough,
      before,
    }, {
      { plugin = "first", to = vim.json.decode(updated.stdout)[1].to },
      vim.json.decode(updated.stdout)[2],
      repos.git(opt .. "first", "rev-parse", "HEAD"),
      repos.git(opt .. "second", "rev-parse", "HEAD"),
    })
  end)
  t.it("updates a plugin on a tag without waiting and says so", function()
    home = repos.home()
    local first = repos.repository(home, "first", { ["plugin/first.lua"] = { "" } })
    local second = repos.repository(home, "second", { ["plugin/second.lua"] = { "" } })
    repos.git(first, "tag", "v1")
    local tagged = config:format(vim.fn.getcwd(), first, second):gsub('(src = [^,]+first"),', '%1, version = "v1",')
    vim.fn.writefile(vim.split(tagged, "\n"), home .. "/init.lua")
    nvim(home, "require('pantry.packtools').json('restore')")
    commit(first, 0)
    local young = repos.git(first, "rev-parse", "HEAD")
    repos.git(first, "tag", "-f", "v1")

    local updated = nvim(home, "io.stdout:write(vim.json.encode(require('pantry.packtools').actions().update()))")

    local rows = vim.json.decode(updated.stdout)
    t.eq({
      { from = rows[1].from, plugin = "first", to = young },
      { info = true, message = "updated without waiting: version ranges and tags don't wait", plugin = "first" },
    }, rows)
  end)
end)

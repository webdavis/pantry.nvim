local Helpers = require("tests.helpers")
local n = Helpers.n

local M = {}

M.env = { GIT_CONFIG_GLOBAL = "/dev/null", GIT_CONFIG_NOSYSTEM = "1" }

M.git = function(cwd, ...)
  local done = vim
    .system({ "git", "-c", "user.name=t", "-c", "user.email=t@t", ... }, { cwd = cwd, env = M.env })
    :wait()
  assert(done.code == 0, done.stderr)
  return vim.trim(done.stdout)
end

M.repository = function(home, name, files)
  local repo = home .. "/repos/" .. name
  for path, lines in pairs(files) do
    vim.fn.mkdir(vim.fs.dirname(repo .. "/" .. path), "p")
    vim.fn.writefile(lines, repo .. "/" .. path)
  end
  M.git(repo, "init", "-q")
  M.git(repo, "add", ".")
  M.git(repo, "commit", "-q", "-m", "plugin")
  return repo
end

M.home = function()
  local made = vim.fn.tempname()
  vim.fn.mkdir(made, "p")
  return vim.uv.fs_realpath(made)
end

M.xdg = function(home)
  return vim.tbl_extend("force", M.env, {
    XDG_DATA_HOME = home .. "/data",
    XDG_CONFIG_HOME = home .. "/config",
    XDG_STATE_HOME = home .. "/state",
  })
end

M.start = function(home)
  n.clear({ args = { "-u", "scripts/minimal_init.lua" }, env = M.xdg(home) })
  n.exec_lua("vim.opt.packpath:prepend(...)", home .. "/data/nvim/site")
end

return M

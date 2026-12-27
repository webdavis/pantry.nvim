-- vim.pack reads its lock file once per Neovim, so a fresh Neovim takes the changed revision from it.
local child = [[
local name, rev, path = arg[1], arg[2], arg[3]
if vim.fn.exists("+packlockfile") == 1 then
  vim.go.packlockfile = path
end
local lock = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
lock.plugins[name].rev = rev
vim.fn.writefile(vim.split(vim.json.encode(lock), "\n"), path)
vim.pack.update({ name }, { force = true, offline = true, target = "lockfile" })
]]

local lock_path = require("pantry.packtools.adapters.lock_path")

return function(name, rev)
  local script = vim.fn.tempname() .. ".lua"
  vim.fn.writefile(vim.split(child, "\n"), script)
  local argv = { vim.v.progpath, "--clean", "--headless", "-l", script, name, rev, lock_path() }
  local done = vim.system(argv):wait()
  vim.fn.delete(script)
  if done.code ~= 0 then
    error(done.stderr, 0)
  end
end

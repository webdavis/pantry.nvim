-- vim.pack reads its lock file once per Neovim, so a fresh Neovim takes the changed revision from it.
local child = [[
local name, rev = arg[1], arg[2]
local path = vim.fn.stdpath("config") .. "/nvim-pack-lock.json"
local lock = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
lock.plugins[name].rev = rev
vim.fn.writefile(vim.split(vim.json.encode(lock), "\n"), path)
vim.pack.update({ name }, { force = true, offline = true, target = "lockfile" })
]]

return function(name, rev)
  local script = vim.fn.tempname() .. ".lua"
  vim.fn.writefile(vim.split(child, "\n"), script)
  local done = vim.system({ vim.v.progpath, "--clean", "--headless", "-l", script, name, rev }):wait()
  vim.fn.delete(script)
  if done.code ~= 0 then
    error(done.stderr, 0)
  end
end

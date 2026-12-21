local M = {}

M.field = function(module, field)
  return require(module)[field]
end

M.schema = function(module, field)
  local values = {}
  for key, entry in pairs(require(module)[field]) do
    values[key] = entry.default
  end
  return values
end

M.fresh_rows = function(dir, main, module)
  local here = debug.getinfo(1, "S").source:sub(2)
  local child = vim.fs.joinpath(vim.fs.dirname(here), "fresh_defaults.lua")
  local root = vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(here)))))
  local run = vim.system({ vim.v.progpath, "--clean", "--headless", "-l", child, dir, main, module, root }):wait()
  return run.code == 0 and vim.json.decode(run.stdout) or nil
end

return M

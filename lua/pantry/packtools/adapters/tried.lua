local json_file = require("pantry.packtools.adapters.json_file")
local try = require("pantry.packtools.core.try")

local state = function()
  return vim.fn.stdpath("state") .. "/packtools/tried.json"
end

local folder = function(name)
  return vim.fn.stdpath("data") .. "/packtools/try/" .. name
end

local M = {}

M.read = function()
  return json_file(state())
end

M.write = function(tried)
  local file = state()
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  vim.fn.writefile({ vim.json.encode(tried) }, file .. ".part")
  assert(vim.uv.fs_rename(file .. ".part", file))
end

M.clone = function(src, name)
  local path = folder(name)
  vim.fn.delete(path, "rf")
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local done = vim.system({ "git", "clone", "--quiet", "--depth", "1", src, path }, { text = true }):wait()
  if done.code ~= 0 then
    error(done.stderr, 0)
  end
  return path
end

M.use_path = function(path)
  vim.opt.runtimepath:prepend(path)
  for _, file in ipairs(vim.fn.globpath(path, "plugin/**/*.{vim,lua}", false, true)) do
    vim.cmd.source(vim.fn.fnameescape(file))
  end
end

M.remove_stale_and_load_kept = function(plugins)
  local tried = M.read()
  local gone = try.stale(tried, plugins)
  for _, name in ipairs(gone) do
    vim.fn.delete(folder(name), "rf")
    tried[name] = nil
  end
  if #gone > 0 then
    M.write(tried)
  end
  for _, name in ipairs(try.kept(tried, plugins)) do
    if vim.v.vim_did_init == 1 then
      M.use_path(folder(name))
    else
      vim.opt.runtimepath:prepend(folder(name))
    end
  end
end

return M

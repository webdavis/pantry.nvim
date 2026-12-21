local child = [[
local path = arg[1]
for i = #arg, 1, -1 do
  vim.opt.runtimepath:prepend(arg[i])
end
for _, file in ipairs(vim.fn.globpath(path, "plugin/**/*.{vim,lua}", false, true)) do
  vim.cmd.source(vim.fn.fnameescape(file))
end
for name, kind in vim.fs.dir(path .. "/lua") do
  require(kind == "file" and name:gsub("%.lua$", "") or name)
end
]]

local paths = function(names)
  return vim.tbl_map(function(plugin)
    return plugin.path
  end, vim.pack.get(names, { info = false }))
end

local M = {}

M.load = function(name, extras)
  local script = vim.fn.tempname() .. ".lua"
  vim.fn.writefile(vim.split(child, "\n"), script)
  local argv = vim.list_extend({ vim.v.progpath, "--clean", "--headless", "-l", script }, paths({ name }))
  local done = vim.system(vim.list_extend(argv, #extras > 0 and paths(extras) or {}), { text = true }):wait()
  vim.fn.delete(script)
  return { code = done.code, stderr = done.stderr or "" }
end

M.modules = function()
  local found = {}
  for _, plugin in ipairs(vim.pack.get(nil, { info = false })) do
    local tops = {}
    for name in vim.fs.dir(plugin.path .. "/lua") do
      tops[#tops + 1] = (name:gsub("%.lua$", ""))
    end
    found[plugin.spec.name] = tops
  end
  return found
end

return M

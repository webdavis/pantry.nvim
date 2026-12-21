local child = [[
local path = arg[1]
vim.opt.runtimepath:prepend(path)
for _, file in ipairs(vim.fn.globpath(path, "plugin/**/*.{vim,lua}", false, true)) do
  vim.cmd.source(vim.fn.fnameescape(file))
end
for name, kind in vim.fs.dir(path .. "/lua") do
  require(kind == "file" and name:gsub("%.lua$", "") or name)
end
]]

return function(name)
  local path = vim.pack.get({ name }, { info = false })[1].path
  local script = vim.fn.tempname() .. ".lua"
  vim.fn.writefile(vim.split(child, "\n"), script)
  local done = vim.system({ vim.v.progpath, "--clean", "--headless", "-l", script, path }, { text = true }):wait()
  vim.fn.delete(script)
  return { code = done.code, stderr = done.stderr or "" }
end

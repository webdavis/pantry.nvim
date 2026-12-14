local M = {}

local source_all = function(root, folder)
  for _, file in ipairs(vim.fn.globpath(root, folder .. "/**/*.{vim,lua}", false, true)) do
    vim.cmd.source(vim.fn.fnameescape(file))
  end
end

M.load = function(entry)
  local starting = vim.v.vim_did_init == 0
  local root = entry.dir
  if root then
    vim.opt.runtimepath:append(root)
  else
    vim.cmd.packadd({ entry.name, bang = starting })
    root = vim.fn.globpath(vim.o.packpath, "pack/*/opt/" .. entry.name, false, true)[1]
  end
  if starting or not root then
    return
  end
  if entry.dir then
    source_all(root, "plugin")
  end
  source_all(root, "after/plugin")
  source_all(root, "ftdetect")
end

return M

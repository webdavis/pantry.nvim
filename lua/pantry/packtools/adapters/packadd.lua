local M = {}

local source_all = function(root, folder)
  for _, file in ipairs(vim.fn.globpath(root, folder .. "/**/*.{vim,lua}", false, true)) do
    vim.cmd.source(vim.fn.fnameescape(file))
  end
end

M.load = function(entry)
  local starting = vim.v.vim_did_init == 0
  if not entry.dir then
    vim.cmd.packadd({ entry.name, bang = starting })
    return
  end
  vim.opt.runtimepath:append(entry.dir)
  if not starting then
    source_all(entry.dir, "plugin")
  end
end

return M

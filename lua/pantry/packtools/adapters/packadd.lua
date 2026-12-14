local files = require("pantry.packtools.adapters.files")

local M = {}

local source_all = function(root, folder)
  for _, file in ipairs(vim.fn.globpath(root, folder .. "/**/*.{vim,lua}", false, true)) do
    vim.cmd.source(vim.fn.fnameescape(file))
  end
end

M.load = function(entry)
  local starting = vim.v.vim_did_init == 0
  if entry.dir then
    vim.opt.runtimepath:append(entry.dir)
  else
    vim.cmd.packadd({ entry.name, bang = starting })
  end
  local root = files.root(entry)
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

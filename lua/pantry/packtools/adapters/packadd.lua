local files = require("pantry.packtools.adapters.files")
local sourcing = require("pantry.packtools.core.sourcing")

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
  if not root then
    return
  end
  for _, folder in ipairs(sourcing.folders(entry, starting)) do
    source_all(root, folder)
  end
end

return M

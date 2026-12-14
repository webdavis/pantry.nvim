local files = require("pantry.packtools.adapters.files")
local sourcing = require("pantry.packtools.core.sourcing")

local M = {}

local source_all = function(root, folder)
  for _, file in ipairs(vim.fn.globpath(root, folder .. "/**/*.{vim,lua}", false, true)) do
    vim.cmd.source(vim.fn.fnameescape(file))
  end
end

M.load = function(entry, why)
  local starting = vim.v.vim_did_init == 0
  if entry.dir then
    vim.opt.runtimepath:append(entry.dir)
  else
    vim.cmd.packadd({ entry.name, bang = true })
  end
  local root = files.root(entry)
  if not root then
    return
  end
  for _, folder in ipairs(sourcing.folders(entry, starting, why)) do
    source_all(root, folder)
  end
end

M.detect = function(entry)
  local starting, screen = vim.v.vim_did_init == 0, #vim.api.nvim_list_uis() > 0
  local root = sourcing.detects(entry, starting, screen) and files.root(entry)
  if not root then
    return
  end
  vim.cmd("augroup filetypedetect")
  local ok, wrong = pcall(source_all, root, "ftdetect")
  vim.cmd("augroup END")
  if not ok then
    error(wrong, 0)
  end
end

return M

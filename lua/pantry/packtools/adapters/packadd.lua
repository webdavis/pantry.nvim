local files = require("pantry.packtools.adapters.files")
local sourcing = require("pantry.packtools.core.sourcing")

local M = {}

local source_all = function(root, folder)
  if not vim.uv.fs_stat(root .. "/" .. folder) then
    return {}
  end
  local sourced = vim.fn.globpath(root, folder .. "/**/*.{vim,lua}", false, true)
  for _, file in ipairs(sourced) do
    vim.cmd.source(vim.fn.fnameescape(file))
  end
  return sourced
end

local read_group = "packtools_read"

-- Neovim reads the plugin files of the whole path after the init file, so a file read during init is skipped then.
-- v:vim_did_init turns 1 just before that read, so a :runtime in the init file still runs the file.
local skip_startup_read = function(file)
  local group = vim.api.nvim_create_augroup(read_group, { clear = false })
  vim.api.nvim_create_autocmd("SourceCmd", {
    group = group,
    pattern = vim.fn.fnameescape(vim.fn.resolve(vim.fs.dirname(file)) .. "/" .. vim.fs.basename(file)),
    callback = function(args)
      if vim.v.vim_did_init == 0 then
        vim.cmd.source(vim.fn.fnameescape(args.file))
        return
      end
      return true
    end,
  })
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    once = true,
    callback = function()
      pcall(vim.api.nvim_del_augroup_by_name, read_group)
    end,
  })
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
    for _, file in ipairs(source_all(root, folder)) do
      if starting then
        skip_startup_read(file)
      end
    end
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

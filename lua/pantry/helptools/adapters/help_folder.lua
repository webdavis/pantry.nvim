local M = {}

M.path = function()
  return vim.fs.joinpath(vim.fn.stdpath("data"), "helptools")
end

M.write = function(name, lines, replaces)
  local folder = M.path()
  local doc = vim.fs.joinpath(folder, "doc")
  vim.fn.mkdir(doc, "p")
  vim.fn.delete(vim.fs.joinpath(doc, replaces .. ".txt"))
  local path = vim.fs.joinpath(doc, name .. ".txt")
  vim.fn.writefile(lines, path)
  if not vim.tbl_contains(vim.api.nvim_list_runtime_paths(), folder) then
    vim.opt.rtp:append(folder)
  end
  vim.cmd.helptags(vim.fn.fnameescape(doc))
  return path
end

M.pages = function()
  local doc = vim.fs.joinpath(M.path(), "doc")
  return vim.tbl_map(function(file)
    return { file = file, lines = vim.fn.readfile(file) }
  end, vim.fn.globpath(doc, "*.txt", false, true))
end

return M

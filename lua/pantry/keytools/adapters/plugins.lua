local M = {}

M.roots = function()
  return {
    plugins = vim.api.nvim_list_runtime_paths(),
    config = vim.fn.stdpath("config"),
    runtime = vim.env.VIMRUNTIME,
  }
end

return M

local M = {}

M.draws_background = function(name)
  local look = vim.api.nvim_get_hl(0, { name = name, link = false })
  if vim.o.termguicolors then
    return look.bg ~= nil or look.reverse == true
  end
  return look.ctermbg ~= nil or (look.cterm or {}).reverse == true
end

return M

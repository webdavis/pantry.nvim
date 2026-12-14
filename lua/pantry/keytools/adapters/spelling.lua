local M = {}

local MOST = 9

M.suggestions = function()
  local bad = vim.fn.spellbadword(vim.fn.expand("<cword>"))[1]
  if bad == "" then
    return nil
  end
  return vim.fn.spellsuggest(bad, MOST)
end

return M

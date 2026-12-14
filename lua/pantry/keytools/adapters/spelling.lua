local M = {}

local MOST = 9

local text_of = function(mode)
  if mode ~= "x" then
    return vim.fn.expand("<cword>")
  end
  return table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }), " ")
end

M.suggestions = function(mode)
  local text = text_of(mode)
  local bad = vim.fn.spellbadword(text)[1]
  if bad == "" then
    return nil
  end
  return vim.fn.spellsuggest(mode == "x" and text or bad, MOST)
end

return M

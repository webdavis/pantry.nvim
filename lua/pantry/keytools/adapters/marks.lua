local M = {}

local LONGEST = 200

local line_text = function(buffer, line)
  local text = vim.api.nvim_buf_get_lines(buffer, line - 1, line, false)[1] or ""
  return vim.fn.strcharpart(text, 0, LONGEST)
end

M.list = function()
  local buffer = vim.api.nvim_get_current_buf()
  local list = {}
  for _, mark in ipairs(vim.list_extend(vim.fn.getmarklist(buffer), vim.fn.getmarklist())) do
    local line = mark.pos[2]
    local file = mark.file and mark.pos[1] ~= buffer and vim.fn.fnamemodify(mark.file, ":~:.") or nil
    list[#list + 1] =
      { name = mark.mark:sub(2), line = line, file = file, text = not file and line_text(buffer, line) or nil }
  end
  return list
end

return M

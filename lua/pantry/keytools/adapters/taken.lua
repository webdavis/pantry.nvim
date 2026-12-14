local M = {}

local found

M.record = function(kind)
  found = { kind = kind, from = vim.api.nvim_buf_get_mark(0, "["), to = vim.api.nvim_buf_get_mark(0, "]") }
end

local text_of = function(take)
  local line = vim.api.nvim_buf_get_lines(0, take.from[1] - 1, take.from[1], true)[1]
  local last = take.to[2] + 1
  return line:sub(take.from[2] + 1, last + vim.str_utf_end(line, last))
end

M.of = function(record)
  found = nil
  vim.go.operatorfunc = "v:lua.require'pantry.keytools.adapters.taken'.record"
  vim.cmd("normal! g@" .. table.concat(record.keys))
  return found and text_of(found)
end

return M

local M = {}

local found

M.record = function(kind)
  found = { kind = kind, from = vim.api.nvim_buf_get_mark(0, "["), to = vim.api.nvim_buf_get_mark(0, "]") }
end

local text_of = function(take)
  if take.to[1] > take.from[1] then
    return take.to[1] - take.from[1] + 1
  end
  local line = vim.api.nvim_buf_get_lines(0, take.from[1] - 1, take.from[1], true)[1]
  local last = take.to[2] + 1
  return line:sub(take.from[2] + 1, last + vim.str_utf_end(line, last))
end

local MARKS = { "[", "]", "<", ">" }

-- Neovim saves and restores what . repeats around every call of a Vim function, and a lambda is one.
local quietly = function(command)
  vim.api.nvim_eval(("{c -> execute(c, 'silent!')}(%s)"):format(vim.fn.string(command)))
end

M.of = function(record)
  local view, marks, operatorfunc = vim.fn.winsaveview(), {}, vim.go.operatorfunc
  for _, mark in ipairs(MARKS) do
    marks[mark] = vim.api.nvim_buf_get_mark(0, mark)
  end
  found = nil
  vim.go.operatorfunc = "v:lua.require'pantry.keytools.adapters.taken'.record"
  quietly("normal! g@" .. vim.keycode(table.concat(record.keys)))
  vim.go.operatorfunc = operatorfunc
  for mark, at in pairs(marks) do
    vim.api.nvim_buf_set_mark(0, mark, at[1], at[2], {})
  end
  vim.fn.winrestview(view)
  return found and text_of(found)
end

return M

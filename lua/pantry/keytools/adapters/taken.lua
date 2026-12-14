local runner = require("pantry.keytools.adapters.runner")

local M = {}

local found

M.record = function(kind)
  found = { kind = kind, from = vim.api.nvim_buf_get_mark(0, "["), to = vim.api.nvim_buf_get_mark(0, "]") }
end

local TAKEN, LARGEST = 80, 1024 * 1024

local text_of = function(take)
  if take.to[1] > take.from[1] then
    return take.to[1] - take.from[1] + 1
  end
  local line = vim.api.nvim_buf_get_lines(0, take.from[1] - 1, take.from[1], true)[1]
  local last = take.to[2] + 1
  local stop = math.min(last + vim.str_utf_end(line, last), take.from[2] + 4 * TAKEN)
  return vim.fn.strcharpart(line:sub(take.from[2] + 1, stop), 0, TAKEN)
end

local MARKS = { "[", "]", "<", ">" }

-- Neovim saves and restores what . repeats around every call of a Vim function, and a lambda is one.
local quietly = function(command)
  vim.api.nvim_eval(("{c -> execute(c, 'silent!')}(%s)"):format(vim.fn.string(command)))
end

M.of = function(record)
  if vim.api.nvim_buf_get_offset(0, vim.api.nvim_buf_line_count(0)) > LARGEST then
    return nil
  end
  local view, marks, operatorfunc = vim.fn.winsaveview(), {}, vim.go.operatorfunc
  local visual = vim.fn.visualmode()
  for _, mark in ipairs(MARKS) do
    marks[mark] = vim.fn.getpos("'" .. mark)
  end
  found = nil
  vim.go.operatorfunc = "v:lua.require'pantry.keytools.adapters.taken'.record"
  if record.through then
    local rest = table.concat(record.keys, "", #record.through.keys + 1)
    quietly("normal g@" .. vim.keycode(runner.copy(record.through) .. rest))
  elseif record.id then
    quietly("normal g@" .. vim.keycode(runner.copy(record)))
  else
    quietly("normal! g@" .. vim.keycode(table.concat(record.keys)))
  end
  vim.go.operatorfunc = operatorfunc
  if visual ~= "" and vim.fn.visualmode() ~= visual then
    quietly("normal! " .. visual .. "\27")
  end
  for mark, at in pairs(marks) do
    vim.fn.setpos("'" .. mark, at)
  end
  vim.fn.winrestview(view)
  return found and text_of(found)
end

return M

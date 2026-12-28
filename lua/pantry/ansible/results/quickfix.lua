local M = {}

local before

local select = function(nr)
  vim.cmd(("silent %dchistory"):format(nr))
end

M.add = function(title, items)
  local current = vim.fn.getqflist({ id = 0 }).id
  vim.fn.setqflist({}, " ", { nr = "$", title = title, items = items })
  local id = vim.fn.getqflist({ nr = "$", id = 0 }).id
  local back = vim.fn.getqflist({ id = current, nr = 0 }).nr
  if back > 0 then
    select(back)
  end
  return id
end

M.show = function(id)
  local nr = vim.fn.getqflist({ id = id, nr = 0 }).nr
  if nr == 0 then
    return false
  end
  select(nr)
  if vim.bo.buftype ~= "quickfix" then
    before = vim.api.nvim_get_current_buf()
  end
  vim.cmd.copen()
  vim.keymap.set("n", "q", function()
    if not pcall(vim.cmd.cclose) then
      local is_there = before and vim.api.nvim_buf_is_valid(before)
      vim.api.nvim_win_set_buf(0, is_there and before or vim.api.nvim_create_buf(true, false))
    end
  end, { buffer = true, nowait = true })
  return true
end

return M

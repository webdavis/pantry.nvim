local tab = require("pantry.ansible.tab")

local M = {}

local scratch = function(win, lines, label, close)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].undolevels = -1
  vim.bo[buf].modifiable = false
  vim.api.nvim_win_set_buf(win, buf)
  vim.wo[win].winbar = label:gsub("%%", "%%%%")
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_win_is_valid(win) then
      close(vim.api.nvim_win_get_tabpage(win))
    end
  end, { buffer = buf, nowait = true })
  return buf
end

M.open = function(sides, labels, stacked, back)
  local source = vim.api.nvim_get_current_buf()
  local close = function(page)
    tab.close(page, source)
    back()
  end
  vim.cmd.tabnew()
  local blank = vim.api.nvim_get_current_buf()
  vim.bo[blank].bufhidden = "wipe"
  local first = vim.api.nvim_get_current_win()
  if sides.prepared then
    vim.bo[scratch(first, sides.prepared, labels.before .. "   " .. labels.legend, close)].filetype = "diff"
    return
  end
  scratch(first, sides.before, labels.before, close)
  vim.cmd(stacked and "belowright split" or "belowright vsplit")
  local second = vim.api.nvim_get_current_win()
  scratch(second, sides.after, labels.after .. "   " .. labels.legend, close)
  for _, win in ipairs({ first, second }) do
    vim.api.nvim_win_call(win, function()
      vim.cmd.diffthis()
    end)
  end
end

return M

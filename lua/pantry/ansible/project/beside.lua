local placement = require("pantry.ansible.project.core.placement")

local M = {}

M.new = function()
  local beside = {}
  local shown = {}

  beside.show = function(source, name, target, lines)
    local buf = shown[source]
    if not (buf and vim.api.nvim_buf_is_valid(buf)) then
      buf = vim.api.nvim_create_buf(false, true)
      vim.bo[buf].bufhidden = "wipe"
      vim.bo[buf].undofile = false
      shown[source] = buf
    end
    pcall(vim.api.nvim_buf_set_name, buf, name)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = vim.filetype.match({ filename = target }) or ""
    if vim.fn.bufwinid(buf) == -1 then
      local win = vim.fn.bufwinid(source)
      win = win ~= -1 and win or vim.api.nvim_get_current_win()
      vim.api.nvim_open_win(buf, false, { split = placement.side(vim.api.nvim_win_get_width(win)), win = win })
    end
  end

  beside.close = function()
    for _, buf in pairs(shown) do
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    end
    shown = {}
  end

  return beside
end

return M

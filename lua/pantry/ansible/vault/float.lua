local scratch = require("pantry.ansible.vault.scratch")
local words = require("pantry.ansible.vault.present.notices")

local M = {}

local CLOSE_ON = { "CursorMoved", "CursorMovedI", "InsertEnter", "BufLeave", "WinLeave" }

M.new = function(deps)
  local float = {}
  local shown, buffers = {}, {}

  local track = function(buf)
    buffers[buf] = true
    vim.api.nvim_create_autocmd("BufWipeout", {
      buffer = buf,
      callback = function()
        buffers[buf] = nil
      end,
    })
    return buf
  end

  local close = function(win)
    shown[win] = nil
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end

  float.show = function(lines, group)
    float.close_all()
    local source = vim.api.nvim_get_current_buf()
    local buf = track(scratch.new(function()
      deps.notify(words.value_not_written())
    end))
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modified = false
    vim.bo[buf].modifiable = false
    local width = 1
    for _, line in ipairs(lines) do
      width = math.max(width, vim.fn.strdisplaywidth(line))
    end
    local win = vim.api.nvim_open_win(buf, false, {
      relative = "cursor",
      row = 1,
      col = 0,
      width = math.min(width, math.max(vim.o.columns - 4, 1)),
      height = 1,
      style = "minimal",
      focusable = false,
    })
    vim.wo[win].wrap = true
    vim.api.nvim_win_set_height(win, math.min(vim.api.nvim_win_text_height(win, {}).all, math.max(vim.o.lines - 4, 1)))
    shown[win] = true
    vim.api.nvim_create_autocmd(CLOSE_ON, {
      group = group,
      buffer = source,
      once = true,
      callback = function()
        vim.schedule(function()
          close(win)
        end)
      end,
    })
  end

  float.close_all = function()
    for win in pairs(shown) do
      close(win)
    end
    for buf in pairs(buffers) do
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end

  return float
end

return M

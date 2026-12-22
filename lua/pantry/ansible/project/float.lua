local frame = require("pantry.ansible.frame")

local style = require("pantry.ansible.present.style")

local M = {}

local max_width = function()
  return math.max(20, math.min(80, vim.o.columns - 4))
end

local max_height = function()
  return math.max(3, vim.o.lines - 6)
end

M.new = function()
  local float = {}
  local current

  local open = function(lines, focus)
    local buf, win = vim.lsp.util.open_floating_preview(lines, "markdown", {
      focus_id = "pantry.ansible.hover",
      focus = focus,
      border = frame.border(),
      title = { { " Ansible ", style.HEADING } },
      max_width = max_width(),
      max_height = max_height(),
    })
    if current and current.win == win then
      return current
    end
    frame.name(buf, "ansible://hover")
    frame.opaque(win)
    frame.inset(win)
    vim.api.nvim_win_set_width(win, math.min(vim.api.nvim_win_get_width(win) + 2, max_width()))
    current = { win = win, at = vim.api.nvim_win_get_cursor(0) }
    return current
  end

  float.show = function(lines)
    local stale = current and vim.api.nvim_win_is_valid(current.win)
    if stale and not vim.deep_equal(current.at, vim.api.nvim_win_get_cursor(0)) then
      vim.api.nvim_win_close(current.win, true)
    end
    return open(lines, true)
  end

  float.replace = function(shown, lines)
    if current ~= shown or not vim.api.nvim_win_is_valid(shown.win) then
      return
    end
    local buf = vim.api.nvim_win_get_buf(shown.win)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    local width = 1
    for _, line in ipairs(lines) do
      width = math.max(width, vim.fn.strdisplaywidth(line))
    end
    vim.api.nvim_win_set_config(shown.win, {
      width = math.min(width + 2, max_width()),
      height = math.min(#lines, max_height()),
    })
  end

  return float
end

return M

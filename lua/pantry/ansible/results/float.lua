local frame = require("pantry.ansible.frame")
local layout = require("pantry.ansible.core.layout")
local text = require("pantry.ansible.present.text")

local M = {}

local MAX_WIDTH, WIDE = 100, 60

local editor = function()
  return { columns = vim.o.columns, lines = vim.o.lines }
end

-- The widest a card's lines may be, and whether the editor is wide enough for its long form.
local size = function()
  return layout.card(editor(), MAX_WIDTH, 1).width, vim.o.columns >= WIDE
end

local plain = function(row)
  return type(row) == "string" and row or text.plain(row)
end

local open = function(opened, kind)
  local float = {}
  local back = vim.api.nvim_get_current_win()
  local buf = frame.buffer("ansible://" .. kind, "pantry-ansible-" .. kind)
  local win, group, mapped = nil, nil, {}

  local config = function(lines, footer, title)
    local width = math.max(text.width(plain(footer)), text.width(title)) + 2
    for _, line in ipairs(lines) do
      width = math.max(width, text.width(plain(line)) + 1)
    end
    return frame.config(layout.card(editor(), width, #lines), title, footer)
  end

  float.show = function(lines, keys, cursor, footer, title)
    frame.paint(buf, lines)
    if win then
      vim.api.nvim_win_set_config(win, config(lines, footer, title))
    else
      win = vim.api.nvim_open_win(buf, true, config(lines, footer, title))
      vim.wo[win].wrap = false
      frame.opaque(win)
    end
    for _, lhs in ipairs(mapped) do
      pcall(vim.keymap.del, "n", lhs, { buffer = buf })
    end
    mapped = vim.tbl_keys(keys)
    for lhs, action in pairs(keys) do
      vim.keymap.set("n", lhs, action, { buffer = buf, nowait = true })
    end
    vim.api.nvim_win_set_cursor(win, { math.max(1, math.min(cursor or 1, #lines)), 0 })
  end

  float.is_open = function()
    return win ~= nil
  end

  float.close = function(stay)
    if not win then
      return
    end
    local closing = win
    win = nil
    opened[float] = nil
    vim.api.nvim_del_augroup_by_id(group)
    pcall(vim.api.nvim_win_close, closing, true)
    if not stay and vim.api.nvim_win_is_valid(back) and vim.api.nvim_get_current_win() ~= back then
      vim.api.nvim_set_current_win(back)
    end
  end

  opened[float] = true
  group = vim.api.nvim_create_augroup("pantry.ansible.float." .. buf, {})
  vim.api.nvim_create_autocmd("WinLeave", {
    group = group,
    buffer = buf,
    callback = function()
      vim.schedule(function()
        float.close(true)
      end)
    end,
  })
  return float
end

M.new = function()
  local opened = {}
  return {
    size = size,
    open = function(kind)
      return open(opened, kind)
    end,
    close_all = function()
      for float in pairs(opened) do
        float.close()
      end
    end,
  }
end

return M

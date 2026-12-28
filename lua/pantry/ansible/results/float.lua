local layout = require("pantry.ansible.core.layout")

local M = {}

local MAX_WIDTH = 80

local editor = function()
  return { columns = vim.o.columns, lines = vim.o.lines }
end

local size = function()
  local rect = layout.outer(editor(), MAX_WIDTH, 0)
  return rect.width, rect.wide
end

local open = function(opened)
  local float = {}
  local back = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local win, group, mapped = nil, nil, {}

  local config = function(height, footer)
    local rect = layout.outer(editor(), MAX_WIDTH, height + (footer and 1 or 0))
    return {
      relative = "editor",
      row = rect.row,
      col = rect.col,
      width = rect.width,
      height = math.max(1, rect.height - (footer and 1 or 0)),
      style = "minimal",
      border = footer and { "", "", "", "", "", " ", "", "" } or "none",
      -- Neovim draws the footer one column in, so a leading space is dropped to line it up with the text.
      footer = footer and { { (footer:gsub("^ ", "")), "NormalFloat" } } or "",
      zindex = 60,
    }
  end

  -- `lay_out` shows the same screen again when the editor changes size. It is given the cursor's line.
  float.show = function(lay_out, lines, keys, cursor, footer)
    float.lay_out = lay_out
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    if win then
      vim.api.nvim_win_set_config(win, config(#lines, footer))
    else
      win = vim.api.nvim_open_win(buf, true, config(#lines, footer))
      vim.wo[win].wrap = false
    end
    for _, lhs in ipairs(mapped) do
      pcall(vim.keymap.del, "n", lhs, { buffer = buf })
    end
    mapped = vim.tbl_keys(keys)
    for lhs, action in pairs(keys) do
      vim.keymap.set("n", lhs, action, { buffer = buf, nowait = true })
    end
    vim.api.nvim_win_set_cursor(win, { math.min(cursor or 1, #lines), 0 })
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
  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      float.lay_out(vim.api.nvim_win_get_cursor(win)[1])
    end,
  })
  return float
end

M.new = function()
  local opened = {}
  return {
    size = size,
    open = function()
      return open(opened)
    end,
    close_all = function()
      for float in pairs(opened) do
        float.close()
      end
    end,
  }
end

return M

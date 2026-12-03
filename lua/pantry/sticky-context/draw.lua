local M = {}

M.new = function()
  local draw = {}
  local headers = {}

  local header_of = function(win)
    local header = headers[win]
    if header and vim.api.nvim_win_is_valid(header) then
      return header
    end
  end

  draw.hide = function(win)
    local header = header_of(win)
    if header then
      vim.api.nvim_win_close(header, true)
    end
    headers[win] = nil
  end

  draw.hide_all = function()
    for win in pairs(headers) do
      draw.hide(win)
    end
  end

  draw.show = function(win, rows)
    if #rows == 0 then
      return draw.hide(win)
    end
    local place = {
      relative = "win",
      win = win,
      row = 0,
      col = 0,
      width = vim.api.nvim_win_get_width(win),
      height = #rows,
      focusable = false,
      style = "minimal",
      border = "none",
    }
    local header = header_of(win)
    if header then
      vim.api.nvim_win_set_config(header, place)
    else
      place.noautocmd = true
      local buf = vim.api.nvim_create_buf(false, true)
      vim.bo[buf].bufhidden = "wipe"
      header = vim.api.nvim_open_win(buf, false, place)
      headers[win] = header
    end
    local lines = {}
    for index, row in ipairs(rows) do
      lines[index] = row.text
    end
    vim.api.nvim_buf_set_lines(vim.api.nvim_win_get_buf(header), 0, -1, false, lines)
  end

  return draw
end

return M

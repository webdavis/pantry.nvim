local M = {}

local buffer, window

local line = function(row)
  return row.key .. "  " .. (row.desc or row.count and "+" .. row.count or "")
end

M.show = function(rows)
  local lines = vim.tbl_map(line, rows)
  if not (buffer and vim.api.nvim_buf_is_valid(buffer)) then
    buffer = vim.api.nvim_create_buf(false, true)
  end
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  local width = 1
  for _, text in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(text))
  end
  local config = {
    relative = "editor",
    anchor = "SE",
    row = vim.o.lines - vim.o.cmdheight - 1,
    col = vim.o.columns,
    width = math.min(width, vim.o.columns - 2),
    height = math.max(1, math.min(#lines, vim.o.lines - vim.o.cmdheight - 3)),
    style = "minimal",
    border = "single",
    focusable = false,
    zindex = 200,
  }
  if window and vim.api.nvim_win_is_valid(window) then
    vim.api.nvim_win_set_config(window, config)
  else
    config.noautocmd = true
    window = vim.api.nvim_open_win(buffer, false, config)
  end
  vim.cmd.redraw()
end

M.show_after = function(ms, rows)
  local timer, cancelled = vim.uv.new_timer(), false
  local stop = function()
    if not timer:is_closing() then
      timer:close()
    end
  end
  timer:start(
    ms,
    0,
    vim.schedule_wrap(function()
      stop()
      if not cancelled then
        M.show(rows)
      end
    end)
  )
  return function()
    cancelled = true
    stop()
  end
end

M.hide = function()
  if window and vim.api.nvim_win_is_valid(window) then
    vim.api.nvim_win_close(window, true)
  end
  if buffer and vim.api.nvim_buf_is_valid(buffer) then
    vim.api.nvim_buf_delete(buffer, { force = true })
  end
  window, buffer = nil, nil
end

return M

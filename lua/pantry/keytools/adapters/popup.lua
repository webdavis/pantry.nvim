local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.keytools.popup")
local buffer, window

local links = {
  KeytoolsNormal = "NormalFloat",
  KeytoolsBorder = "FloatBorder",
  KeytoolsKey = "Identifier",
  KeytoolsText = "NormalFloat",
  KeytoolsGroup = "Keyword",
  KeytoolsRare = "Comment",
  KeytoolsFaint = "NonText",
  KeytoolsTaken = "String",
}

local colours = function()
  for name, link in pairs(links) do
    vim.api.nvim_set_hl(0, name, { link = link, default = true })
  end
  local faint = vim.api.nvim_get_hl(0, { name = "NonText", link = false })
  vim.api.nvim_set_hl(0, "KeytoolsTitle", { fg = faint.fg, ctermfg = faint.ctermfg, italic = true, default = true })
end

local text_of = function(row)
  local text = ""
  for _, chunk in ipairs(row) do
    text = text .. chunk[1]
  end
  return text
end

local paint = function(rows)
  vim.api.nvim_buf_clear_namespace(buffer, namespace, 0, -1)
  for line, row in ipairs(rows) do
    local col = 0
    for _, chunk in ipairs(row) do
      if chunk[2] then
        vim.api.nvim_buf_set_extmark(
          buffer,
          namespace,
          line - 1,
          col,
          { end_col = col + #chunk[1], hl_group = chunk[2] }
        )
      end
      col = col + #chunk[1]
    end
  end
end

M.show = function(layout)
  local lines = vim.tbl_map(text_of, layout.rows)
  if not (buffer and vim.api.nvim_buf_is_valid(buffer)) then
    buffer = vim.api.nvim_create_buf(false, true)
  end
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  colours()
  paint(layout.rows)
  local config = {
    relative = "editor",
    anchor = "SE",
    row = vim.o.lines - vim.o.cmdheight - 2,
    col = vim.o.columns - 1,
    width = math.min(layout.width, vim.o.columns - 2),
    height = math.max(1, math.min(#lines, vim.o.lines - vim.o.cmdheight - 3)),
    style = "minimal",
    border = "rounded",
    focusable = false,
    zindex = 200,
  }
  if window and vim.api.nvim_win_is_valid(window) then
    vim.api.nvim_win_set_config(window, config)
  else
    config.noautocmd = true
    window = vim.api.nvim_open_win(buffer, false, config)
    vim.wo[window].winhighlight = "Normal:KeytoolsNormal,FloatBorder:KeytoolsBorder"
  end
  vim.cmd.redraw()
end

M.show_after = function(ms, layout)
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
        M.show(layout)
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

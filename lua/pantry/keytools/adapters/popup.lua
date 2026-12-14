local mix = require("pantry.keytools.colour_mix").mix

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.keytools.popup")
local buffer, window

local BACKGROUND = 0x14161b

local links = {
  KeytoolsKey = "Identifier",
  KeytoolsGroup = "Keyword",
  KeytoolsFaint = "NonText",
  KeytoolsLegendText = "Comment",
  KeytoolsTaken = "String",
}

local fg = function(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false }).fg
end

local colours = function()
  local set = function(name, attributes)
    vim.api.nvim_set_hl(0, name, vim.tbl_extend("force", attributes, { default = true }))
  end
  for name, link in pairs(links) do
    set(name, { link = link })
  end
  local border, text = fg("FloatBorder"), fg("NormalFloat") or fg("Normal")
  set("KeytoolsNormal", { fg = text, bg = BACKGROUND })
  set("KeytoolsBorder", { fg = border, bg = BACKGROUND })
  set("KeytoolsText", { fg = text })
  set("KeytoolsHeader", { fg = fg("KeytoolsGroup"), bold = true })
  set("KeytoolsTitle", { fg = fg("Comment"), bold = true })
  set("KeytoolsRule", { fg = border and mix(border, BACKGROUND, 40) })
  set("KeytoolsLegendKey", { fg = border })
  local background = vim.api.nvim_get_hl(0, { name = "KeytoolsNormal", link = false }).bg or BACKGROUND
  for _, base in ipairs({ "KeytoolsKey", "KeytoolsText", "KeytoolsGroup", "KeytoolsTaken" }) do
    local colour = fg(base)
    for _, strength in ipairs({ 78, 42 }) do
      vim.api.nvim_set_hl(0, base .. strength, { fg = colour and mix(colour, background, strength) })
    end
  end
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
    height = math.max(1, math.min(#lines, math.floor(vim.o.lines * 9 / 10) - 2)),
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
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("pantry.keytools.popup", {}),
      callback = colours,
    })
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
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.keytools.popup")
end

return M

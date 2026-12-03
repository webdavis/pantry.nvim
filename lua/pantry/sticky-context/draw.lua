local gradient = require("pantry.sticky-context.present.gradient")

local M = {}

local TEETH_STOPS = { "PantryStickyContextTeethStart", "PantryStickyContextTeethMiddle", "PantryStickyContextTeethEnd" }

local colour_of = function(group)
  return vim.api.nvim_get_hl(0, { name = group, link = false }).fg or 0
end

local tooth_groups = function(count)
  local groups = {}
  for tooth, colour in ipairs(gradient.across(vim.tbl_map(colour_of, TEETH_STOPS), count)) do
    groups[tooth] = "PantryStickyContextTooth" .. tooth
    vim.api.nvim_set_hl(0, groups[tooth], { fg = colour })
  end
  return groups
end

local namespace = vim.api.nvim_create_namespace("pantry.sticky-context")

M.define_highlights = function()
  vim.api.nvim_set_hl(0, "PantryStickyContext", { link = "NormalFloat", default = true })
  vim.api.nvim_set_hl(0, "PantryStickyContextTeethInactive", { link = "NonText", default = true })
  vim.api.nvim_set_hl(0, "PantryStickyContextNumber", { link = "CursorLineNr", default = true })
  vim.api.nvim_set_hl(0, "PantryStickyContextTeethStart", { link = "Function", default = true })
  vim.api.nvim_set_hl(0, "PantryStickyContextTeethMiddle", { link = "Keyword", default = true })
  vim.api.nvim_set_hl(0, "PantryStickyContextTeethEnd", { link = "Constant", default = true })
end

M.new = function()
  local draw = {}
  local headers = {}
  local pinned_lines = {}

  local header_of = function(win)
    local header = headers[win]
    if header and vim.api.nvim_win_is_valid(header) then
      return header
    end
  end

  draw.line_at = function(win, row)
    return header_of(win) and (pinned_lines[win] or {})[row] or nil
  end

  draw.hide = function(win)
    local header = header_of(win)
    if header then
      vim.api.nvim_win_close(header, true)
    end
    headers[win] = nil
    pinned_lines[win] = nil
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
      vim.wo[header].winhighlight = "NormalFloat:PantryStickyContext"
      vim.w[header].pantry_sticky_context = true
      headers[win] = header
    end
    local lines = {}
    pinned_lines[win] = {}
    for index, row in ipairs(rows) do
      lines[index] = row.text
      pinned_lines[win][index] = row.line
    end
    local buf = vim.api.nvim_win_get_buf(header)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    for index, row in ipairs(rows) do
      vim.api.nvim_buf_set_extmark(buf, namespace, index - 1, row.number.from, {
        end_col = row.number.to,
        hl_group = "PantryStickyContextNumber",
      })
      local groups = row.active and tooth_groups(#(row.teeth or {})) or {}
      for tooth, span in ipairs(row.teeth or {}) do
        vim.api.nvim_buf_set_extmark(
          buf,
          namespace,
          index - 1,
          span.from,
          { end_col = span.to, hl_group = groups[tooth] or "PantryStickyContextTeethInactive" }
        )
      end
      for _, span in ipairs(row.colours) do
        vim.api.nvim_buf_set_extmark(buf, namespace, index - 1, span.from, { end_col = span.to, hl_group = span.group })
      end
    end
  end

  return draw
end

return M

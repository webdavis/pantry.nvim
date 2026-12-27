local gradient = require("pantry.sticky-context.present.gradient")
local shade = require("pantry.sticky-context.present.shade")

local M = {}

local TEETH_STOPS = { "PantryStickyContextTeethStart", "PantryStickyContextTeethMiddle", "PantryStickyContextTeethEnd" }

local colour_of = function(group)
  return vim.api.nvim_get_hl(0, { name = group, link = false }).fg or 0
end

local tooth_groups = function(count, define)
  local groups = {}
  for tooth, colour in ipairs(gradient.across(vim.tbl_map(colour_of, TEETH_STOPS), count)) do
    groups[tooth] = "PantryStickyContextTooth" .. tooth
    define(groups[tooth], { fg = colour })
  end
  return groups
end

local namespace = vim.api.nvim_create_namespace("pantry.sticky-context")

local definition_of = function(group)
  return vim.api.nvim_get_hl(0, { name = group, create = false })
end

M.new = function()
  local draw = {}
  local headers = {}
  local pinned_lines = {}
  local owned = {}

  local define = function(group, definition)
    local current = definition_of(group)
    if (next(current) == nil or vim.deep_equal(current, owned[group])) and not vim.deep_equal(current, definition) then
      vim.api.nvim_set_hl(0, group, definition)
      owned[group] = definition_of(group)
    end
  end

  local define_backgrounds = function()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local light = vim.o.background == "light"
    if not normal.bg then
      define("PantryStickyContext", { link = "NormalFloat" })
      define("PantryStickyContextFacts", { link = "CursorLine" })
      return
    end
    local float = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false })
    local header_bg = shade.header(normal.bg, light)
    local terminal_header, terminal_band =
      shade.terminal_layers(normal.ctermbg or shade.terminal(normal.bg), header_bg, shade.band(header_bg, light), light)
    define("PantryStickyContext", { fg = float.fg or normal.fg, bg = header_bg, ctermbg = terminal_header })
    local header = vim.api.nvim_get_hl(0, { name = "PantryStickyContext", link = false })
    local band = shade.band(header.bg or normal.bg, light)
    define("PantryStickyContextFacts", { bg = band, ctermbg = terminal_band })
  end

  draw.define_highlights = function()
    define_backgrounds()
    define("PantryStickyContextTeethInactive", { link = "NonText" })
    define("PantryStickyContextNumber", { link = "CursorLineNr" })
    define("PantryStickyContextLit", { link = "DiagnosticWarn" })
    define("PantryStickyContextFactName", { bold = true })
    define("PantryStickyContextFactWord", { link = "Comment" })
    define("PantryStickyContextFactCallers", { link = "Function" })
    define("PantryStickyContextFactCalls", { link = "Character" })
    define("PantryStickyContextFactGit", { link = "Constant" })
    define("PantryStickyContextFactAdded", { link = "Added" })
    define("PantryStickyContextFactRemoved", { link = "Removed" })
    define("PantryStickyContextFactPassed", { link = "DiagnosticOk" })
    define("PantryStickyContextFactFailed", { fg = colour_of("DiagnosticError"), bold = true })
    define("PantryStickyContextFactWarn", { link = "DiagnosticWarn" })
    define("PantryStickyContextFactError", { link = "DiagnosticError" })
    define("PantryStickyContextTeethStart", { link = "Function" })
    define("PantryStickyContextTeethMiddle", { link = "Keyword" })
    define("PantryStickyContextTeethEnd", { link = "Constant" })
  end

  draw.clear_highlights = function()
    for group, definition in pairs(owned) do
      if vim.deep_equal(definition_of(group), definition) then
        vim.api.nvim_set_hl(0, group, {})
      end
    end
    owned = {}
  end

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
      vim.wo[header].wrap = false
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
        hl_group = row.lit and "PantryStickyContextLit" or "PantryStickyContextNumber",
      })
      local groups = row.active and tooth_groups(#(row.teeth or {}), define) or {}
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
      if row.band then
        vim.api.nvim_buf_set_extmark(
          buf,
          namespace,
          index - 1,
          row.band.from,
          { end_col = row.band.to, hl_group = "PantryStickyContextFacts" }
        )
      end
      for _, span in ipairs(row.spans or {}) do
        vim.api.nvim_buf_set_extmark(buf, namespace, index - 1, span.from, { end_col = span.to, hl_group = span.group })
      end
    end
  end

  return draw
end

return M

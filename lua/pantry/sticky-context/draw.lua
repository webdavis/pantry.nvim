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

-- Finds the colours of a capture group, falling back from "@keyword.lua" to "@keyword" as Neovim does.
local resolved = function(group)
  local name = group
  while name do
    local found = vim.api.nvim_get_hl(0, { name = name, link = false, create = false })
    if next(found) then
      return found
    end
    name = name:match("^(.*)%.[^.]+$")
  end
  return {}
end

local WORD_SHARE = 0.4
-- Keeps the header of a split above the search scrollbar and under the floats that open over it.
local SPLIT_HEADER_ZINDEX = 21
-- A new float takes the values that `:set` gave these.
local WINDOW_OPTIONS = {
  cursorbind = false,
  diff = false,
  foldenable = false,
  rightleft = false,
  scrollbind = false,
  winblend = 0,
  wrap = false,
}

M.new = function()
  local draw = {}
  local headers = {}
  local pinned_lines = {}
  local owned = {}
  local legible = {}
  -- Neovim can refuse to open a window for a while, so the next try uses the same buffer.
  local unshown

  local define = function(group, definition)
    local current = definition_of(group)
    if (next(current) == nil or vim.deep_equal(current, owned[group])) and not vim.deep_equal(current, definition) then
      vim.api.nvim_set_hl(0, group, definition)
      owned[group] = definition_of(group)
    end
  end

  local text_colour = function()
    return resolved("PantryStickyContext").fg or resolved("Normal").fg
  end

  local legible_group = function(group, background)
    local key = group .. ":" .. tostring(background)
    if not legible[key] then
      local found = resolved(group)
      legible[key] = group
      local text = text_colour()
      if background and text and found.fg and shade.contrast(found.fg, background) < 3 then
        local name = ("PantryStickyContextLegible_%s_%06x"):format(group:gsub("%W", "_"), background)
        found.fg = shade.legible(found.fg, background, text)
        vim.api.nvim_set_hl(0, name, found)
        legible[key] = name
      end
    end
    return legible[key]
  end

  local define_backgrounds = function()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local light = vim.o.background == "light"
    if not normal.bg then
      define("PantryStickyContext", { link = "NormalFloat" })
      define("PantryStickyContextFacts", { link = "CursorLine" })
      define("PantryStickyContextFactWord", { link = "Comment" })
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
    local text = header.fg or normal.fg
    local word_fg = text and shade.legible(gradient.blend(text, band, WORD_SHARE), band, text)
    local word = word_fg and { fg = word_fg, ctermfg = shade.terminal(word_fg) }
    define("PantryStickyContextFactWord", word or { link = "Comment" })
  end

  draw.define_highlights = function()
    for _, name in pairs(legible) do
      if name:find("^PantryStickyContextLegible_") then
        vim.api.nvim_set_hl(0, name, {})
      end
    end
    legible = {}
    define_backgrounds()
    define("PantryStickyContextTeethInactive", { link = "NonText" })
    define("PantryStickyContextNumber", { link = "CursorLineNr" })
    define("PantryStickyContextLit", { link = "DiagnosticWarn" })
    define("PantryStickyContextFactName", { bold = true })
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
    for _, name in pairs(legible) do
      if name:find("^PantryStickyContextLegible_") then
        vim.api.nvim_set_hl(0, name, {})
      end
    end
    legible = {}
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
    local header = header_of(win)
    if not header then
      return nil
    end
    -- The row counts from the edge of the window, so a border or a winbar pushes the header down.
    local offset = vim.fn.win_screenpos(header)[1] - vim.fn.win_screenpos(win)[1]
    return pinned_lines[win][row - offset]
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

  draw.show = function(win, rows, tab_stops)
    if #rows == 0 then
      return draw.hide(win)
    end
    local own = vim.api.nvim_win_get_config(win)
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
      zindex = own.zindex and own.zindex + 1 or SPLIT_HEADER_ZINDEX,
      hide = own.hide,
    }
    local header = header_of(win)
    if header then
      vim.api.nvim_win_set_config(header, place)
    else
      place.noautocmd = true
      if not (unshown and vim.api.nvim_buf_is_valid(unshown)) then
        unshown = vim.api.nvim_create_buf(false, true)
        vim.bo[unshown].bufhidden = "wipe"
      end
      header = vim.api.nvim_open_win(unshown, false, place)
      unshown = nil
      for name, value in pairs(WINDOW_OPTIONS) do
        vim.wo[header][name] = value
      end
      vim.wo[header].winhighlight = "NormalFloat:PantryStickyContext"
      -- Without this, `:fclose` and `:only` close the header.
      if vim.fn.exists("+winpinned") == 1 then
        vim.wo[header].winpinned = true
      end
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
    vim.bo[buf].vartabstop = tab_stops
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    local header_bg = resolved("PantryStickyContext").bg
    for index, row in ipairs(rows) do
      vim.api.nvim_buf_set_extmark(buf, namespace, index - 1, row.number.from, {
        end_col = row.number.to,
        hl_group = legible_group(row.lit and "PantryStickyContextLit" or "PantryStickyContextNumber", header_bg),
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
      local background = row.band and resolved("PantryStickyContextFacts").bg or header_bg
      for _, span in ipairs(row.colours) do
        local group = legible_group(span.group, header_bg)
        vim.api.nvim_buf_set_extmark(buf, namespace, index - 1, span.from, { end_col = span.to, hl_group = group })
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
        local group = legible_group(span.group, background)
        vim.api.nvim_buf_set_extmark(buf, namespace, index - 1, span.from, { end_col = span.to, hl_group = group })
      end
    end
  end

  return draw
end

return M

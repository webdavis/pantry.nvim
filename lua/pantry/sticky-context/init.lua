local header = require("pantry.sticky-context.present.header")
local numbers = require("pantry.sticky-context.present.numbers")
local pins = require("pantry.sticky-context.core.pins")
local colours = require("pantry.sticky-context.read.colours")
local scopes = require("pantry.sticky-context.read.scopes")

local M = {}

local defaults = { height = 4 }
local config = defaults
local on = false
local Draw = require("pantry.sticky-context.draw")
local draw = Draw.new()
local group = "pantry.sticky-context"

local TEETH_ROWS = 1

local kinds_of = function(buf)
  local language = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
  local found, kinds = pcall(require, "pantry.sticky-context.languages." .. tostring(language))
  return found and kinds or nil
end

local chain_at_cursor = function(buf, cursor)
  local kinds = kinds_of(buf)
  local parser = kinds and vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    return {}
  end
  parser:parse({ cursor[1] - 1, cursor[1] })
  local node = vim.treesitter.get_node({ bufnr = buf, pos = { cursor[1] - 1, cursor[2] } })
  return scopes.chain(node, cursor[1], kinds)
end

local refresh = function(win)
  if vim.api.nvim_win_get_config(win).relative ~= "" then
    return
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local info = vim.fn.getwininfo(win)[1]
  local chosen = pins.choose(chain_at_cursor(buf, cursor), {
    height = config.height,
    room = cursor[1] - info.topline - TEETH_ROWS,
    top_line = info.topline,
  })
  local labels = numbers.of_pinned(chosen.pinned, cursor[1])
  local lines = {}
  for index, scope in ipairs(chosen.pinned) do
    lines[index] = {
      number = labels[index],
      text = vim.api.nvim_buf_get_lines(buf, scope.line - 1, scope.line, false)[1],
      colours = colours.of_line(buf, scope.line),
    }
  end
  draw.show(
    win,
    header.rows(lines, { gutter = info.textoff, width = info.width, hidden = numbers.of_hidden(chosen.hidden) })
  )
end

M.is_enabled = function()
  return on
end

M.enable = function()
  on = true
  local id = vim.api.nvim_create_augroup(group, {})
  Draw.define_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", { group = id, callback = Draw.define_highlights })
  vim.api.nvim_create_autocmd(
    { "CursorMoved", "CursorMovedI", "WinScrolled", "BufWinEnter", "TextChanged", "TextChangedI" },
    {
      group = id,
      callback = function()
        refresh(vim.api.nvim_get_current_win())
      end,
    }
  )
  refresh(vim.api.nvim_get_current_win())
end

M.disable = function()
  on = false
  vim.api.nvim_create_augroup(group, {})
  draw.hide_all()
end

local validate = function(opts)
  vim.validate("pantry.sticky-context", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.sticky-context.height", opts.height, function(value)
    return type(value) == "number" and value >= 0 and value % 1 == 0
  end, true, "a whole number, 0 or more")
  vim.validate("pantry.sticky-context.enabled", opts.enabled, "boolean", true)
end

M.setup = function(opts)
  validate(opts)
  config = vim.tbl_extend("force", defaults, opts or {})
  M.disable()
  if config.enabled ~= false then
    M.enable()
  end
end

return M

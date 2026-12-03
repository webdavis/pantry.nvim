local header = require("pantry.sticky-context.present.header")
local numbers = require("pantry.sticky-context.present.numbers")
local Dials = require("pantry.sticky-context.core.dials")
local keys = require("pantry.keys")
local lines = require("pantry.sticky-context.core.lines")
local pins = require("pantry.sticky-context.core.pins")
local colours = require("pantry.sticky-context.read.colours")
local views = require("pantry.sticky-context.core.views")
local Memory = require("pantry.sticky-context.read.memory")
local Kinds = require("pantry.sticky-context.read.kinds")
local scopes = require("pantry.sticky-context.read.scopes")

local M = {}

local defaults = {
  height = 4,
  remember = false,
  heights = {},
  keys = { fewer = "<M-->", more = "<M-=>", previous_view = "<M-_>", next_view = "<M-+>", peek = "<M-0>" },
}
local config = defaults
local on = false
local dials = Dials.new({ default = defaults.height })
local keymaps = keys.new()
local Draw = require("pantry.sticky-context.draw")
local draw = Draw.new()
local group = "pantry.sticky-context"

local TEETH_ROWS = 1

local memory = Memory.new(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "sticky-context.json"))

local file_of = function(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name ~= "" and name or buf
end

local kinds = Kinds.new({
  list = function(language)
    local found, list = pcall(require, "pantry.sticky-context.languages." .. language)
    return found and list or nil
  end,
  folds = function(language)
    return vim.treesitter.query.get(language, "folds")
  end,
})

local chain_at_cursor = function(buf, cursor)
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    return {}
  end
  local row = cursor[1] - 1
  local root = parser:parse({ row, row + 1 })[1]:root()
  local node = vim.treesitter.get_node({ bufnr = buf, pos = { row, cursor[2] } })
  local chain = scopes.chain(node, cursor[1], kinds.at(parser:lang(), root, buf, row))
  for _, scope in ipairs(chain) do
    scope.text = vim.api.nvim_buf_get_lines(buf, scope.line - 1, scope.line, false)[1]
  end
  return lines.worth_pinning(chain)
end

local rows_between = function(win, from, to)
  return vim.api.nvim_win_call(win, function()
    local rows = 0
    local line = from
    while line < to do
      local fold_end = vim.fn.foldclosedend(line)
      line = (fold_end == -1 and line or fold_end) + 1
      rows = rows + 1
    end
    return rows
  end)
end

local refresh = function(win)
  if vim.api.nvim_win_get_config(win).relative ~= "" then
    return
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local info = vim.fn.getwininfo(win)[1]
  local chosen = pins.choose(views.show(chain_at_cursor(buf, cursor), dials.view(file_of(buf))), {
    height = dials.height(file_of(buf), vim.bo[buf].filetype),
    room = dials.is_peeked(file_of(buf)) and info.height - TEETH_ROWS or cursor[1] - info.topline - TEETH_ROWS,
    top_line = info.topline,
  })
  for _, scope in ipairs(chosen.pinned) do
    scope.distance = rows_between(win, scope.line, cursor[1])
  end
  local labels = numbers.of_pinned(chosen.pinned)
  local lines = {}
  for index, scope in ipairs(chosen.pinned) do
    lines[index] = {
      number = labels[index],
      text = scope.text,
      colours = colours.of_line(buf, scope.line),
    }
  end
  draw.show(
    win,
    header.rows(lines, {
      gutter = info.textoff,
      leftcol = info.leftcol,
      width = info.width,
      hidden = numbers.of_hidden(chosen.hidden),
      active = win == vim.api.nvim_get_current_win(),
    })
  )
end

local turn = function(dial)
  return function()
    local buf = vim.api.nvim_get_current_buf()
    dials[dial](file_of(buf), vim.bo[buf].filetype)
    if config.remember then
      memory.save(dials.set_heights())
    end
    refresh(vim.api.nvim_get_current_win())
  end
end

local descriptions = {
  fewer = "Show fewer context lines",
  more = "Show more context lines",
  previous_view = "Show the previous view",
  next_view = "Show the next view",
  peek = "Show every level until the cursor moves",
}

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
      callback = function(event)
        if event.event == "CursorMoved" or event.event == "CursorMovedI" then
          dials.end_peek(file_of(event.buf))
        end
        refresh(vim.api.nvim_get_current_win())
      end,
    }
  )
  vim.api.nvim_create_autocmd("WinEnter", {
    group = id,
    callback = function()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        refresh(win)
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = id,
    callback = function(event)
      draw.hide(tonumber(event.match))
    end,
  })
  for dial, lhs in pairs(config.keys) do
    if lhs then
      keymaps.map("n", lhs, turn(dial), { desc = "sticky-context: " .. descriptions[dial] })
    end
  end
  refresh(vim.api.nvim_get_current_win())
end

M.disable = function()
  on = false
  keymaps.unmap()
  vim.api.nvim_create_augroup(group, {})
  draw.hide_all()
end

local rows = function(value)
  return type(value) == "number" and value >= 0 and value % 1 == 0
end

local validate = function(opts)
  vim.validate("pantry.sticky-context", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.sticky-context.height", opts.height, rows, true, "a whole number, 0 or more")
  vim.validate("pantry.sticky-context.heights", opts.heights, "table", true)
  for filetype, height in pairs(opts.heights or {}) do
    vim.validate("pantry.sticky-context.heights." .. filetype, height, rows, false, "a whole number, 0 or more")
  end
  vim.validate("pantry.sticky-context.keys", opts.keys, "table", true)
  for dial, lhs in pairs(opts.keys or {}) do
    vim.validate("pantry.sticky-context.keys." .. dial, descriptions[dial], "string", false, "the name of a dial")
    vim.validate("pantry.sticky-context.keys." .. dial, lhs, { "string", "boolean" })
  end
  vim.validate("pantry.sticky-context.remember", opts.remember, "boolean", true)
  vim.validate("pantry.sticky-context.enabled", opts.enabled, "boolean", true)
end

M.setup = function(opts)
  validate(opts)
  config = vim.tbl_deep_extend("force", defaults, opts or {})
  M.disable()
  dials = Dials.new(
    vim.tbl_extend("force", config.heights, { default = config.height }),
    config.remember and memory.load() or {}
  )
  if config.enabled ~= false then
    M.enable()
  end
end

return M

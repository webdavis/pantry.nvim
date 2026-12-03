local blocks = require("pantry.blocks")
local header = require("pantry.sticky-context.present.header")
local data = require("pantry.sticky-context.read.data")
local facts = require("pantry.sticky-context.core.facts")
local focus = require("pantry.focus")
local path = require("pantry.sticky-context.present.path")
local Dials = require("pantry.sticky-context.core.dials")
local keys = require("pantry.keys")
local lines = require("pantry.sticky-context.core.lines")
local pins = require("pantry.sticky-context.core.pins")
local placing = require("pantry.sticky-context.present.placing")
local problems = require("pantry.sticky-context.read.problems")
local section = require("pantry.sticky-context.read.section")
local shape = require("pantry.sticky-context.read.shape")
local wording = require("pantry.sticky-context.present.wording")
local colours = require("pantry.sticky-context.read.colours")
local views = require("pantry.sticky-context.core.views")
local Memory = require("pantry.sticky-context.read.memory")

local M = {}

local defaults = {
  height = 4,
  limits = { nesting = 5, complexity = 12, exits = 6 },
  remember = false,
  heights = {},
  keys = {
    fewer = "<M-->",
    more = "<M-=>",
    previous_view = "<M-_>",
    next_view = "<M-+>",
    peek = "<M-0>",
    copy_path = "<leader>ys",
    click = "<LeftMouse>",
  },
}
local config = defaults
local augroup
local dials
local keymaps = keys.new()
local Draw = require("pantry.sticky-context.draw")
local draw = Draw.new()

local TEETH_ROWS = 1

local memory = Memory.new(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "sticky-context.json"), {
  open = io.open,
  mkdir = function(dir)
    vim.fn.mkdir(dir, "p")
  end,
  mkstemp = vim.uv.fs_mkstemp,
  write = vim.uv.fs_write,
  close = vim.uv.fs_close,
  rename = vim.uv.fs_rename,
  unlink = vim.uv.fs_unlink,
})

local file_of = function(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name ~= "" and name or buf
end

local with_text = function(buf, chain)
  for _, scope in ipairs(chain) do
    scope.text = vim.api.nvim_buf_get_lines(buf, scope.line - 1, scope.line, false)[1]
  end
  return chain
end

local chain_at_cursor = function(buf, cursor)
  return lines.worth_pinning(with_text(buf, blocks.chain(buf, cursor)), cursor[1])
end

local copy_path = function()
  local buf = vim.api.nvim_get_current_buf()
  local found = path.of(with_text(buf, blocks.chain(buf, vim.api.nvim_win_get_cursor(0))))
  if found == "" then
    return
  end
  vim.fn.setreg("+", found)
  vim.api.nvim_echo({ { found } }, false, {})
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

local clip_at = function(win, line, leftcol, bytes)
  if leftcol == 0 then
    return 0, 0
  end
  local column = vim.fn.virtcol2col(win, line, leftcol + 1)
  local cells = vim.fn.virtcol({ line, column }, true, win)
  if cells[2] <= leftcol then
    return bytes, 0
  end
  if cells[1] > leftcol then
    return column - 1, 0
  end
  local following = vim.fn.virtcol2col(win, line, cells[2] + 1)
  return following == column and bytes or following - 1, cells[2] - leftcol
end

local function function_node(node, kind_of, row)
  if node:start() == row and kind_of(node) == "function" then
    return node
  end
  for child in node:iter_children() do
    if child:start() <= row and child:end_() >= row then
      local found = function_node(child, kind_of, row)
      if found then
        return found
      end
    end
  end
end

local values_of = function(buf, subject, cursor)
  local root, kind_of = blocks.tree(buf)
  if not root then
    return {}
  end
  if subject.kind == "function" then
    local node = function_node(root, kind_of, subject.line - 1)
    local values = node and shape.of(node, kind_of, buf) or {}
    if vim.diagnostic.is_enabled({ bufnr = buf }) then
      values.problems = problems.count(vim.diagnostic.get(buf), subject)
    end
    return values
  end
  if subject.kind == "section" then
    return section.of(vim.api.nvim_buf_get_lines(buf, subject.line - 1, subject.last, false))
  end
  local row = cursor[1] - 1
  return data.of(root:named_descendant_for_range(row, cursor[2], row, cursor[2]))
end

local facts_of = function(buf, cursor, pinned, room)
  if #pinned == 0 then
    return nil
  end
  local row = facts.row(pinned)
  local chosen = facts.choose(values_of(buf, pinned[row], cursor), config.limits)
  local words = vim.tbl_map(wording.of, chosen)
  local placed = placing.place(words, room(pinned[row]))
  local on = function(texts, offset)
    local list = {}
    for index, text in ipairs(texts) do
      list[index] = { text = text, trouble = chosen[offset + index].trouble }
    end
    return list
  end
  return { row = row, beside = on(placed.beside, 0), below = on(placed.below, #placed.beside) }
end

local refresh = function(win)
  if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_config(win).relative ~= "" then
    return
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local info = vim.fn.getwininfo(win)[1]
  local file = file_of(buf)
  local peeked = dials.is_peeked(file)
  local chain = chain_at_cursor(buf, cursor)
  local chosen = pins.choose(peeked and chain or views.show(chain, dials.view(file)), {
    height = dials.height(file, vim.bo[buf].filetype),
    room = peeked and info.height - TEETH_ROWS or rows_between(win, info.topline, cursor[1]) - TEETH_ROWS,
    top_line = info.topline,
  })
  local lit = focus.lit(win)
  local text_columns = info.width - info.textoff
  local free_rows = rows_between(win, info.topline, cursor[1]) - TEETH_ROWS - #chosen.pinned
  local one_line = dials.height(file, vim.bo[buf].filetype) == 1
  local found = facts_of(buf, cursor, chosen.pinned, function(scope)
    return {
      beside = text_columns - vim.fn.strdisplaywidth(scope.text) + info.leftcol,
      below = one_line and free_rows > 0 and text_columns or 0,
    }
  end)
  local lines = {}
  for index, scope in ipairs(chosen.pinned) do
    local cut, padding = clip_at(win, scope.line, info.leftcol, #scope.text)
    lines[index] = {
      line = scope.line,
      number = rows_between(win, scope.line, cursor[1]),
      text = scope.text,
      cut = cut,
      padding = padding,
      colours = colours.of_line(buf, scope.line),
    }
  end
  draw.show(
    win,
    header.rows(lines, {
      gutter = info.textoff,
      width = info.width,
      hidden = chosen.hidden,
      active = win == vim.api.nvim_get_current_win(),
      lit = lit and pins.opening(chosen.pinned, lit),
      facts = found,
    })
  )
end

local refresh_visible = function()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    refresh(win)
  end
end

local click = function(lhs)
  return function()
    local mouse = vim.fn.getmousepos()
    local line = draw.line_at(mouse.winid, mouse.winrow)
    if not line then
      return lhs
    end
    vim.schedule(function()
      vim.api.nvim_set_current_win(mouse.winid)
      require("pantry.cursor").jump_to_row(line)
    end)
    return ""
  end
end

local turn = function(dial)
  return function()
    local buf = vim.api.nvim_get_current_buf()
    local changed = dials[dial](file_of(buf), vim.bo[buf].filetype)
    if config.remember and changed then
      local saved, err = memory.save(dials.set_heights())
      if not saved then
        vim.notify("sticky-context: could not save heights: " .. err, vim.log.levels.WARN)
      end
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
  copy_path = "Copy the path to the cursor",
  click = "Go to the pinned line under the mouse",
}

M.is_enabled = function()
  return augroup ~= nil
end

M.enable = function()
  if augroup then
    return
  end
  dials = Dials.new(
    vim.tbl_extend("force", config.heights, { default = config.height }),
    config.remember and memory.load() or {}
  )
  local id = vim.api.nvim_create_augroup("pantry.sticky-context", {})
  augroup = id
  draw.define_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", { group = id, callback = draw.define_highlights })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufWinEnter", "TextChanged", "TextChangedI" }, {
    group = id,
    callback = function(event)
      if event.event == "CursorMoved" or event.event == "CursorMovedI" then
        dials.end_peek(file_of(event.buf))
      end
      refresh(vim.api.nvim_get_current_win())
    end,
  })
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = id,
    callback = function(event)
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_get_buf(win) == event.buf then
          refresh(win)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinScrolled", {
    group = id,
    callback = function()
      local changes = vim.v.event
      if next(changes) == nil then
        refresh(vim.api.nvim_get_current_win())
        return
      end
      for key in pairs(changes) do
        local win = tonumber(key)
        if win then
          refresh(win)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    group = id,
    callback = refresh_visible,
  })
  vim.api.nvim_create_autocmd("User", {
    group = id,
    pattern = "PantryFocus",
    callback = refresh_visible,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = id,
    callback = function(event)
      draw.hide(tonumber(event.match))
    end,
  })
  local mapped = {}
  for _, mapping in ipairs(vim.api.nvim_get_keymap("n")) do
    mapped[mapping.lhsraw] = true
    if mapping.lhsrawalt then
      mapped[mapping.lhsrawalt] = true
    end
  end
  for dial, lhs in pairs(config.keys) do
    if lhs and not mapped[vim.keycode(lhs)] then
      local action = dial == "copy_path" and copy_path or dial == "click" and click(lhs) or turn(dial)
      keymaps.map("n", lhs, action, { desc = "sticky-context: " .. descriptions[dial], expr = dial == "click" })
    end
  end
  refresh_visible()
end

M.disable = function()
  if not augroup then
    return
  end
  keymaps.unmap()
  vim.api.nvim_del_augroup_by_id(augroup)
  augroup = nil
  draw.hide_all()
  draw.clear_highlights()
  dials = nil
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
    local option = "pantry.sticky-context.keys." .. tostring(dial)
    vim.validate(option, descriptions[dial], "string", false, "the name of a dial")
    vim.validate(option, lhs, function(value)
      return value == false or type(value) == "string" and value ~= ""
    end, "a nonempty mapping or false")
  end
  vim.validate("pantry.sticky-context.limits", opts.limits, "table", true)
  for name in pairs(defaults.limits) do
    local limit = (opts.limits or {})[name]
    vim.validate("pantry.sticky-context.limits." .. name, limit, rows, true, "a whole number, 0 or more")
  end
  vim.validate("pantry.sticky-context.remember", opts.remember, "boolean", true)
  vim.validate("pantry.sticky-context.enabled", opts.enabled, "boolean", true)
end

M.setup = function(opts)
  validate(opts)
  M.disable()
  config = vim.tbl_deep_extend("force", defaults, opts or {})
  if config.enabled ~= false then
    M.enable()
  end
end

return M

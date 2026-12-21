local api = vim.api
local outline = require("pantry.helptools.core.outline")
local sidebar = require("pantry.helptools.core.sidebar")
local ns = api.nvim_create_namespace("pantry.helptools.sidebar")
local KEYS = {
  { "enter", "go to", short = true },
  { "p", "pin" },
  { "x", "unpin" },
  { "q", "close" },
}

require("pantry.helptools.adapters.highlights")()

local pin_of = function(tag)
  local found = vim.fn.taglist("^" .. vim.fn.escape(tag, "\\.*[]~^$") .. "$")[1]
  return { tag = tag, title = tag, plugin = found and vim.fn.fnamemodify(found.filename, ":t:r") or "" }
end

local paint = function(state)
  local buf = api.nvim_win_get_buf(state.page)
  state.restore[buf] = state.restore[buf] or require("pantry.helptools.adapters.peek")(buf)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  local cursor = api.nvim_win_get_cursor(state.page)
  state.plugin = vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":t:r"):gsub("%-reference$", "")
  state.at = require("pantry.helptools.core.under_cursor")(lines, cursor[1], cursor[2])
  local keys = vim.list_extend(
    vim.deepcopy(KEYS),
    vim.tbl_map(function(action)
      return { action[1], action[2], short = action.kinds and action.kinds[state.at.kind] }
    end, require("pantry.helptools.adapters.sidebar_actions"))
  )
  state.sections = outline(lines)
  state.rows = sidebar({
    page = vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":t:r"),
    sections = state.sections,
    pins = vim.tbl_map(pin_of, state.store.pins()),
    line = api.nvim_win_get_cursor(state.page)[1],
    width = api.nvim_win_get_width(state.pane) - 1,
    height = api.nvim_win_get_height(state.pane),
    at = state.at,
    legend = require("pantry.helptools.core.legend")(keys, api.nvim_win_get_width(state.pane) - 1, state.all_keys),
  })
  local texts, marks = {}, {}
  for i, row in ipairs(state.rows) do
    local col = 0
    for _, chunk in ipairs(row.chunks) do
      marks[#marks + 1] = chunk[2] and { i - 1, col, col + #chunk[1], chunk[2] }
      col = col + #chunk[1]
    end
    texts[i] = table.concat(vim.tbl_map(function(chunk)
      return chunk[1]
    end, row.chunks))
  end
  vim.bo[state.buf].modifiable = true
  api.nvim_buf_set_lines(state.buf, 0, -1, false, texts)
  vim.bo[state.buf].modifiable = false
  api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  for _, mark in pairs(marks) do
    if mark then
      api.nvim_buf_set_extmark(state.buf, ns, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
    end
  end
end

return paint

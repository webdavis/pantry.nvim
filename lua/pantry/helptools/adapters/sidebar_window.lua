local api = vim.api
local outline = require("pantry.helptools.core.outline")
local sidebar = require("pantry.helptools.core.sidebar")
local ns = api.nvim_create_namespace("pantry.helptools.sidebar")
local WIDTH = 36
local KEYS = {
  { "enter", "go to", short = true },
  { "p", "pin" },
  { "x", "unpin" },
  { "q", "close" },
}

for name, link in pairs({ HelptoolsBar = "DiagnosticInfo", HelptoolsRule = "FloatBorder", HelptoolsTitle = "Title" }) do
  api.nvim_set_hl(0, name, { link = link, default = true })
end
api.nvim_set_hl(0, "HelptoolsKey", { link = "Special", default = true })
api.nvim_set_hl(0, "HelptoolsHere", { bold = true, default = true })

local pin_of = function(tag)
  local found = vim.fn.taglist("^" .. vim.fn.escape(tag, "\\.*[]~^$") .. "$")[1]
  return { tag = tag, title = tag, plugin = found and vim.fn.fnamemodify(found.filename, ":t:r") or "" }
end

local paint = function(state)
  local buf = api.nvim_win_get_buf(state.page)
  require("pantry.helptools.adapters.peek")(buf)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  state.sections = outline(lines)
  state.rows = sidebar({
    page = vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":t:r"),
    sections = state.sections,
    pins = vim.tbl_map(pin_of, state.store.pins()),
    line = api.nvim_win_get_cursor(state.page)[1],
    width = api.nvim_win_get_width(state.pane) - 1,
    height = api.nvim_win_get_height(state.pane),
    legend = require("pantry.helptools.core.legend")(KEYS, api.nvim_win_get_width(state.pane) - 1, state.all_keys),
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

local row_under = function(state)
  return state.rows[api.nvim_win_get_cursor(state.pane)[1]] or {}
end

local keys = function(state)
  local go = function()
    local row = row_under(state)
    if not (row.line or row.tag) then
      return
    end
    api.nvim_set_current_win(state.page)
    if row.tag then
      return vim.cmd.help(row.tag)
    end
    vim.cmd("normal! m'")
    api.nvim_win_set_cursor(state.page, { row.line, 0 })
    vim.cmd("normal! zt" .. vim.keycode("<C-y>"))
  end
  local pin = function()
    local section = outline.at(state.sections, api.nvim_win_get_cursor(state.page)[1])
    if section then
      state.store.pin(section.tag)
      paint(state)
    end
  end
  local unpin = function()
    local tag = row_under(state).tag
    if tag then
      state.store.unpin(tag)
      paint(state)
    end
  end
  local close = function()
    api.nvim_win_close(state.pane, true)
  end
  local all_keys = function()
    state.all_keys = not state.all_keys
    paint(state)
  end
  for key, run in pairs({ ["<CR>"] = go, p = pin, x = unpin, q = close, ["g?"] = all_keys }) do
    vim.keymap.set("n", key, run, { buffer = state.buf, nowait = true })
  end
end

local follow = function(state)
  local group = api.nvim_create_augroup("pantry.helptools.sidebar." .. state.pane, {})
  local refresh = function(event)
    if not api.nvim_win_is_valid(state.pane) or not api.nvim_win_is_valid(state.page) then
      return true
    end
    if event.event == "WinClosed" or api.nvim_get_current_win() == state.page then
      paint(state)
    end
  end
  api.nvim_create_autocmd({ "CursorMoved", "BufWinEnter", "WinResized" }, { group = group, callback = refresh })
  api.nvim_create_autocmd("WinClosed", {
    group = group,
    pattern = { tostring(state.page), tostring(state.pane) },
    callback = function()
      api.nvim_del_augroup_by_id(group)
      vim.schedule(function()
        if api.nvim_win_is_valid(state.pane) and #api.nvim_tabpage_list_wins(0) > 1 then
          api.nvim_win_close(state.pane, true)
        end
      end)
    end,
  })
end

return function(store)
  local state = { store = store, page = api.nvim_get_current_win(), buf = api.nvim_create_buf(false, true) }
  vim.bo[state.buf].filetype = "helptools-sidebar"
  state.pane = api.nvim_open_win(
    state.buf,
    false,
    { split = "right", win = state.page, width = math.min(WIDTH, math.floor(vim.o.columns * 0.4)) }
  )
  for option, value in pairs({
    number = false,
    relativenumber = false,
    signcolumn = "no",
    wrap = false,
    winfixwidth = true,
  }) do
    vim.wo[state.pane][option] = value
  end
  paint(state)
  keys(state)
  follow(state)
  return state.pane
end

local api = vim.api
local outline = require("pantry.helptools.core.outline")
local paint = require("pantry.helptools.adapters.sidebar_paint")
local WIDTH = 36
local opened = {}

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
  for _, action in ipairs(require("pantry.helptools.adapters.sidebar_actions")) do
    vim.keymap.set("n", action[1], function()
      if not action.kinds or action.kinds[state.at.kind] then
        action.run(state, state.at)
      end
    end, { buffer = state.buf, nowait = true, desc = action[2] })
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
      for _, restore in pairs(state.restore) do
        restore()
      end
      opened[state.page], opened[state.pane] = nil, nil
      vim.schedule(function()
        if not api.nvim_win_is_valid(state.pane) then
          return
        elseif #api.nvim_list_wins() > 1 then
          api.nvim_win_close(state.pane, true)
        else
          api.nvim_win_set_buf(state.pane, api.nvim_create_buf(true, false))
        end
      end)
    end,
  })
end

return function(store, ports, pinned)
  local open = opened[api.nvim_get_current_win()]
  if open then
    api.nvim_set_current_win(open.pane)
    return open.pane
  end
  local state = {
    store = store,
    ports = ports,
    restore = {},
    page = api.nvim_get_current_win(),
    buf = api.nvim_create_buf(false, true),
  }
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
  if pinned and vim.fn.exists("+winpinned") == 1 then
    vim.wo[state.pane].winpinned = true
  end
  opened[state.page], opened[state.pane] = state, state
  paint(state)
  keys(state)
  follow(state)
  return state.pane
end

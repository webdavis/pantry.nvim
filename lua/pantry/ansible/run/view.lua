local frame = require("pantry.ansible.frame")
local header = require("pantry.ansible.present.header")
local layout = require("pantry.ansible.core.layout")
local ledger = require("pantry.ansible.core.ledger")
local list = require("pantry.ansible.present.list")

local M = {}

local NO_OUTPUT = { "", "No output is kept for this run." }
local SHARE = { width = 0.95, height = 0.8 }
local RULE = { "", "", "", "", "", { "─", "WinSeparator" }, "", "" }
local SEPARATOR = { "", "", "", "", "", "", "", { "│", "WinSeparator" } }
local TAIL = 200

local editor = function()
  return { columns = vim.o.columns, lines = vim.o.lines }
end

local pane = function(rect, border, hidden)
  return {
    relative = "editor",
    row = rect.row,
    col = rect.col,
    width = rect.width,
    height = rect.height,
    style = "minimal",
    border = border or "none",
    zindex = 61,
    hide = hidden,
  }
end

-- The last line with text, since a terminal pads its screen with blank lines.
local last_text = function(buf)
  local count = vim.api.nvim_buf_line_count(buf)
  local first = math.max(0, count - TAIL)
  local lines = vim.api.nvim_buf_get_lines(buf, first, count, false)
  for index = #lines, 1, -1 do
    if lines[index]:match("%S") then
      return first + index
    end
  end
  return count
end

M.size = function()
  return layout.view(editor(), SHARE).output
end

M.new = function(deps)
  local view = {}
  local help = false
  local wins, bufs, placed, shown, front, back, timer, group, ordered

  local is_open = function()
    return wins ~= nil
  end

  local is_ours = function(win)
    return vim.tbl_contains(vim.tbl_values(wins), win)
  end

  local frame_config = function()
    local outer = placed.frame
    local config = frame.config(
      { row = outer.row, col = outer.col, width = outer.width - 2, height = outer.height - 2 },
      shown and header.title(shown, outer.width - 4) or nil,
      header.legend(outer.width - 2, front, help)
    )
    config.focusable = false
    return config
  end

  local place = function()
    placed = layout.view(editor(), SHARE)
    vim.api.nvim_win_set_config(wins.frame, frame_config())
    vim.api.nvim_win_set_config(wins.head, pane(placed.head, RULE))
    vim.api.nvim_win_set_config(wins.output, pane(placed.output, nil, not placed.side and front == "list"))
    vim.api.nvim_win_set_config(
      wins.list,
      pane(placed.list, placed.side and SEPARATOR or nil, not placed.side and front ~= "list")
    )
  end

  -- The cursor of the list sits on the run's number.
  local put = function(line)
    local text = vim.api.nvim_buf_get_lines(bufs.list, line - 1, line, false)[1] or ""
    vim.api.nvim_win_set_cursor(wins.list, { line, math.max(0, (text:find("#", 1, true) or 1) - 1) })
  end

  view.refresh = function()
    if not is_open() then
      return
    end
    ordered = ledger.order(deps.runs())
    vim.api.nvim_win_set_config(wins.frame, frame_config())
    frame.paint(bufs.head, help and header.help(front, shown) or header.lines(shown, deps.now(), placed.head.width))
    frame.paint(bufs.list, list.lines(ordered, placed.list.width, deps.now(), shown, front == "list"))
    for index, run in ipairs(ordered) do
      if run == shown then
        local line = list.line_of(index)
        if vim.api.nvim_win_get_cursor(wins.list)[1] ~= line + 1 or vim.api.nvim_get_current_win() ~= wins.list then
          put(line)
        end
      end
    end
  end

  local focus = function(pane_name)
    front, help = pane_name, false
    place()
    view.refresh()
    vim.api.nvim_set_current_win(wins[pane_name])
    vim.cmd.stopinsert()
  end

  local swap = function()
    focus(front == "list" and "output" or "list")
  end

  local map_keys = function(buf, keys)
    if vim.b[buf].pantry_ansible_view then
      return
    end
    vim.b[buf].pantry_ansible_view = true
    keys.q = view.hide
    keys["?"] = function()
      help = not help
      view.refresh()
    end
    keys.x = function()
      deps.stop(shown)
    end
    keys.r = function()
      deps.rerun(shown)
    end
    keys["<Tab>"] = swap
    for _, lhs in ipairs(deps.toggles()) do
      keys[lhs] = view.hide
    end
    for lhs, run in pairs(keys) do
      vim.keymap.set("n", lhs, run, { buffer = buf, nowait = true })
    end
  end

  local output_keys = function()
    return {
      l = function()
        if placed.side then
          vim.cmd.normal({ "l", bang = true })
        else
          swap()
        end
      end,
    }
  end

  local select = function(run)
    shown = run
    deps.select(run)
    local buf = run.term and vim.api.nvim_buf_is_valid(run.term.buf) and run.term.buf or bufs.empty
    map_keys(buf, output_keys())
    if vim.api.nvim_win_get_buf(wins.output) ~= buf then
      vim.api.nvim_win_set_buf(wins.output, buf)
      frame.opaque(wins.output)
      -- A run that is going keeps the cursor on the last line, so the window follows its output. One that ended or
      -- waits for a password puts it on its last words.
      local still = run.result or run.waiting
      vim.api.nvim_win_set_cursor(wins.output, { still and last_text(buf) or vim.api.nvim_buf_line_count(buf), 0 })
    end
    view.refresh()
  end

  local step = function(by)
    return function()
      local index = math.max(1, math.min(#ordered, (list.run_at(vim.api.nvim_win_get_cursor(wins.list)[1]) or 0) + by))
      if ordered[index] then
        put(list.line_of(index))
      end
    end
  end

  local open = function()
    back = vim.api.nvim_get_current_win()
    placed = layout.view(editor(), SHARE)
    bufs = {
      frame = frame.buffer("ansible://view", "pantry-ansible-view"),
      head = frame.buffer("ansible://view/header", "pantry-ansible-header"),
      list = frame.buffer("ansible://runs", "pantry-ansible-runs"),
      empty = frame.buffer("ansible://view/no-output", "pantry-ansible-output", "hide"),
    }
    frame.paint(bufs.empty, NO_OUTPUT)
    wins = {}
    wins.frame = vim.api.nvim_open_win(bufs.frame, false, frame_config())
    local head = pane(placed.head, RULE)
    head.focusable = false
    wins.head = vim.api.nvim_open_win(bufs.head, false, head)
    wins.list = vim.api.nvim_open_win(bufs.list, false, pane(placed.list, placed.side and SEPARATOR or nil))
    wins.output = vim.api.nvim_open_win(bufs.empty, false, pane(placed.output))
    for _, win in pairs(wins) do
      frame.opaque(win)
    end
    vim.wo[wins.list].wrap = false
    vim.wo[wins.list].cursorline = false
    map_keys(
      bufs.list,
      { ["<CR>"] = swap, l = swap, j = step(1), k = step(-1), ["<Down>"] = step(1), ["<Up>"] = step(-1) }
    )
    map_keys(bufs.empty, output_keys())
    group = vim.api.nvim_create_augroup("pantry.ansible.view", {})
    vim.api.nvim_create_autocmd("WinEnter", {
      group = group,
      callback = function()
        vim.schedule(function()
          if not is_open() then
            return
          end
          local win = vim.api.nvim_get_current_win()
          if not is_ours(win) then
            view.hide(true)
          elseif win ~= wins[front] then
            front, help = win == wins.list and "list" or "output", false
            view.refresh()
          end
        end)
      end,
    })
    vim.api.nvim_create_autocmd("WinClosed", {
      group = group,
      callback = function(event)
        if is_ours(tonumber(event.match)) then
          vim.schedule(function()
            view.hide()
          end)
        end
      end,
    })
    vim.api.nvim_create_autocmd("CursorMoved", {
      group = group,
      buffer = bufs.list,
      callback = function()
        local run = ordered[list.run_at(vim.api.nvim_win_get_cursor(wins.list)[1]) or 0]
        if run and run ~= shown then
          select(run)
        end
      end,
    })
    vim.api.nvim_create_autocmd("VimResized", {
      group = group,
      callback = function()
        place()
        view.refresh()
      end,
    })
    timer = vim.uv.new_timer()
    timer:start(1000, 1000, vim.schedule_wrap(view.refresh))
  end

  view.show = function(run, pane_name)
    pane_name = pane_name or "output"
    if not is_open() then
      front = pane_name
      open()
    end
    select(run)
    focus(pane_name)
  end

  view.hide = function(stay)
    if not is_open() then
      return
    end
    local closing = wins
    wins = nil
    vim.api.nvim_del_augroup_by_id(group)
    timer:close()
    for _, win in pairs(closing) do
      pcall(vim.api.nvim_win_close, win, true)
    end
    for _, buf in pairs(bufs) do
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
    if not stay and vim.api.nvim_win_is_valid(back) then
      vim.api.nvim_set_current_win(back)
    end
  end

  view.showing = function()
    return is_open() and shown or nil
  end

  return view
end

return M

local header = require("pantry.ansible.present.header")
local layout = require("pantry.ansible.core.layout")
local ledger = require("pantry.ansible.core.ledger")
local list = require("pantry.ansible.present.list")

local M = {}

local NO_OUTPUT = { "", "  No output is kept for this run." }

local scratch = function(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = lines and "hide" or "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines or {})
  vim.bo[buf].modifiable = false
  return buf
end

local paint = function(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

local config = function(rect, hidden)
  return {
    relative = "editor",
    row = rect.row,
    col = rect.col,
    width = rect.width,
    height = rect.height,
    style = "minimal",
    border = "none",
    zindex = 60,
    hide = hidden,
  }
end

M.new = function(deps)
  local view = {}
  local wins, bufs, placed, shown, front, back, timer, group, ordered

  local is_open = function()
    return wins ~= nil
  end

  local is_ours = function(win)
    return vim.tbl_contains(vim.tbl_values(wins), win)
  end

  local place = function()
    placed = layout.place({ columns = vim.o.columns, lines = vim.o.lines })
    for name, win in pairs(wins) do
      local folded = not placed.wide
        and ((name == "list" and front ~= "list") or (name == "output" and front == "list"))
      vim.api.nvim_win_set_config(win, config(placed[name], folded))
    end
  end

  view.refresh = function()
    if not is_open() then
      return
    end
    ordered = ledger.order(deps.runs())
    paint(bufs.head, header.lines(shown, deps.now(), placed.head.width))
    paint(bufs.legend, { header.legend(placed.legend.width, front, placed.wide) })
    paint(bufs.list, list.lines(ordered, placed.list.width))
    for index, run in ipairs(ordered) do
      if run == shown then
        vim.api.nvim_win_set_cursor(wins.list, { index + 1, 0 })
      end
    end
  end

  local focus = function(pane)
    front = pane
    place()
    view.refresh()
    vim.api.nvim_set_current_win(wins[pane])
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
        if placed.wide then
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
      vim.api.nvim_win_set_cursor(wins.output, { vim.api.nvim_buf_line_count(buf), 0 })
    end
    view.refresh()
  end

  local open = function()
    back = vim.api.nvim_get_current_win()
    placed = layout.place({ columns = vim.o.columns, lines = vim.o.lines })
    bufs = { head = scratch(), legend = scratch(), list = scratch(), empty = scratch(NO_OUTPUT) }
    wins = {}
    for _, name in ipairs({ "head", "legend" }) do
      local win_config = config(placed[name])
      win_config.focusable = false
      wins[name] = vim.api.nvim_open_win(bufs[name], false, win_config)
    end
    wins.list = vim.api.nvim_open_win(bufs.list, false, config(placed.list))
    wins.output = vim.api.nvim_open_win(bufs.empty, false, config(placed.output))
    vim.wo[wins.list].cursorline = true
    vim.wo[wins.list].wrap = false
    map_keys(bufs.list, { ["<CR>"] = swap, l = swap })
    map_keys(bufs.empty, output_keys())
    group = vim.api.nvim_create_augroup("pantry.ansible.view", {})
    vim.api.nvim_create_autocmd("WinEnter", {
      group = group,
      callback = function()
        vim.schedule(function()
          if is_open() and not is_ours(vim.api.nvim_get_current_win()) then
            view.hide(true)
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
        local run = ordered[vim.api.nvim_win_get_cursor(wins.list)[1] - 1]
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

  view.show = function(run, pane)
    pane = pane or "output"
    if not is_open() then
      front = pane
      open()
    end
    select(run)
    focus(pane)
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

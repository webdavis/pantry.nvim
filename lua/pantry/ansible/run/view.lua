local header = require("pantry.ansible.present.header")
local layout = require("pantry.ansible.core.layout")

local M = {}

local scratch = function()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  return buf
end

local paint = function(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

M.new = function(deps)
  local view = {}
  local wins, shown, back, timer, group, placed

  local is_open = function()
    return wins ~= nil
  end

  view.refresh = function()
    if not is_open() then
      return
    end
    paint(vim.api.nvim_win_get_buf(wins.head), header.lines(shown, deps.now(), placed.head.width))
    paint(vim.api.nvim_win_get_buf(wins.legend), { header.legend(placed.legend.width) })
  end

  local config = function(rect)
    return {
      relative = "editor",
      row = rect.row,
      col = rect.col,
      width = rect.width,
      height = rect.height,
      style = "minimal",
      border = "none",
      zindex = 60,
    }
  end

  local place = function()
    placed = layout.place({ columns = vim.o.columns, lines = vim.o.lines })
    for name, win in pairs(wins) do
      vim.api.nvim_win_set_config(win, config(placed[name]))
    end
    view.refresh()
  end

  local map_keys = function(buf)
    if vim.b[buf].pantry_ansible_view then
      return
    end
    vim.b[buf].pantry_ansible_view = true
    local map = function(lhs, run)
      vim.keymap.set("n", lhs, run, { buffer = buf, nowait = true })
    end
    map("q", view.hide)
    map("x", function()
      deps.stop(shown)
    end)
    map("r", function()
      deps.rerun(shown)
    end)
    for _, lhs in ipairs(deps.toggles()) do
      map(lhs, view.hide)
    end
  end

  local show_output = function()
    local buf = shown.term.buf
    map_keys(buf)
    vim.api.nvim_win_set_buf(wins.output, buf)
    vim.api.nvim_win_set_cursor(wins.output, { vim.api.nvim_buf_line_count(buf), 0 })
  end

  local open = function()
    back = vim.api.nvim_get_current_win()
    placed = layout.place({ columns = vim.o.columns, lines = vim.o.lines })
    wins = {}
    for _, name in ipairs({ "head", "legend" }) do
      local win_config = config(placed[name])
      win_config.focusable = false
      wins[name] = vim.api.nvim_open_win(scratch(), false, win_config)
    end
    wins.output = vim.api.nvim_open_win(shown.term.buf, false, config(placed.output))
    group = vim.api.nvim_create_augroup("pantry.ansible.view", {})
    vim.api.nvim_create_autocmd("WinEnter", {
      group = group,
      callback = function()
        if not vim.tbl_contains(vim.tbl_values(wins), vim.api.nvim_get_current_win()) then
          view.hide(true)
        end
      end,
    })
    vim.api.nvim_create_autocmd("WinClosed", {
      group = group,
      callback = function(event)
        if vim.tbl_contains(vim.tbl_values(wins), tonumber(event.match)) then
          vim.schedule(function()
            view.hide()
          end)
        end
      end,
    })
    vim.api.nvim_create_autocmd("VimResized", { group = group, callback = place })
    timer = vim.uv.new_timer()
    timer:start(1000, 1000, vim.schedule_wrap(view.refresh))
  end

  view.show = function(run)
    shown = run
    if not is_open() then
      open()
    end
    show_output()
    view.refresh()
    vim.api.nvim_set_current_win(wins.output)
    vim.cmd.stopinsert()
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

local targets = require("pantry.jumps.core.textobjects")

local M = {}

local goto_position = function(row, col, set_jumps)
  if set_jumps then
    vim.cmd("normal! m'")
  end
  if vim.api.nvim_get_mode().mode == "no" then
    vim.cmd("normal! v")
  end
  if col == nil then
    col = #vim.api.nvim_buf_get_lines(0, row - 1, row, true)[1]
  end
  vim.api.nvim_win_set_cursor(0, { row, col })
end

local move = function(plugin, direction, start, captures, group)
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  plugin.remember(direction, start, captures, group)
  local set_jumps = plugin.set_jumps()
  for _ = 1, vim.v.count1 do
    local groups = plugin.ranges(buf, captures, group)
    local row, col = targets.target(groups, vim.api.nvim_win_get_cursor(win), direction, start)
    if not row then
      break
    end
    goto_position(row, col, set_jumps)
  end
end

M.new = function(load_plugin)
  local motions = {}
  local plugin

  motions.mover = function(start, captures, group)
    captures = type(captures) == "string" and { captures } or captures
    group = group or "textobjects"
    return function(direction)
      plugin = plugin or load_plugin()
      if plugin then
        move(plugin, direction, start, captures, group)
      end
    end
  end

  motions.class_starts_or_changes = function(captures)
    local class_starts = motions.mover(true, captures)
    return function(direction, count)
      if vim.wo.diff then
        local key = direction > 0 and "]c" or "[c"
        return vim.cmd(("normal! %d%s"):format(count, key))
      end
      class_starts(direction)
    end
  end

  return motions
end

return M

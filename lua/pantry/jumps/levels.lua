local M = {}

local outer = function(ranges, row)
  local found
  for _, range in ipairs(ranges) do
    if range.first < row and row <= range.last and (not found or range.first > found) then
      found = range.first
    end
  end
  return found
end

local inner = function(ranges, row)
  local around
  for _, range in ipairs(ranges) do
    if
      range.first <= row
      and row <= range.last
      and (not around or range.last - range.first < around.last - around.first)
    then
      around = range
    end
  end
  local found
  for _, range in ipairs(ranges) do
    if around and range.first > row and range.first <= around.last and (not found or range.first < found) then
      found = range.first
    end
  end
  return found
end

local destination = function(row, ranges, stack, direction, count)
  for _ = 1, count do
    local target
    if direction < 0 then
      target = outer(ranges, row)
      if target then
        table.insert(stack, row)
      end
    else
      target = table.remove(stack) or inner(ranges, row)
    end
    row = target or row
  end
  return row
end

M.new = function(deps)
  local history = {}
  return function(direction, count)
    local buf = vim.api.nvim_get_current_buf()
    local ranges = deps.ranges(buf)
    if not ranges then
      return deps.paragraph(direction, count)
    end
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local tick = vim.b[buf].changedtick
    local last = history[buf]
    local stack = last and last.row == row and last.tick == tick and last.stack or {}
    local target = destination(row, ranges, stack, direction, count)
    history[buf] = { stack = stack, row = target, tick = tick }
    if target ~= row then
      deps.jump(target)
    end
  end
end

return M

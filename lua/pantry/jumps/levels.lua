local cursor = require("pantry.cursor")
local blocks = require("pantry.blocks")
local paragraphs = require("pantry.jumps.paragraphs")

local M = {}

local history = {}

local remembered = function(buf, row)
  local last = history[buf]
  if last and last.row == row and last.tick == vim.b[buf].changedtick then
    return last.stack
  end
  return {}
end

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

local find = function(buf, row, ranges, direction, count)
  local stack = remembered(buf, row)
  local start = row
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
  history[buf] = { stack = stack, row = row, tick = vim.b[buf].changedtick }
  return row ~= start and row or nil
end

M.forget = function()
  history = {}
end

M.move = function(direction, count)
  local buf = vim.api.nvim_get_current_buf()
  local ranges = blocks.ranges(buf)
  if not ranges then
    return paragraphs.move(direction, count)
  end
  local target = find(buf, vim.api.nvim_win_get_cursor(0)[1], ranges, direction, count)
  if target then
    cursor.jump_to_row(target)
  end
end

return M

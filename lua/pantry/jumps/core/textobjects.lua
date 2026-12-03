local M = {}

M.target = function(groups, from, direction, start)
  local current_row, current_col = from[1] - 1, from[2]
  local target_row, target_col, best_score
  local consider = function(row, col, byte, at_eol)
    local row_delta = (row - current_row) * direction
    local col_delta = (col - current_col) * direction
    local score = byte * direction
    if (row_delta > 0 or (row_delta == 0 and col_delta > 0)) and (not best_score or score < best_score) then
      target_row, target_col, best_score = row + 1, col, score
      if at_eol then
        target_col = nil
      end
    end
  end

  for _, ranges in ipairs(groups) do
    if start ~= false then
      for _, range in ipairs(ranges) do
        consider(range[1], range[2], range[3])
      end
    end
    if start ~= true then
      for _, range in ipairs(ranges) do
        if range[5] == 0 then
          consider(range[4] - 1, 0, range[6], true)
        else
          consider(range[4], range[5] - 1, range[6])
        end
      end
    end
  end
  return target_row, target_col
end

return M

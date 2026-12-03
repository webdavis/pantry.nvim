local M = {}

local text = function(lines)
  return table.concat(lines, "\n") .. "\n"
end

--- Each range is the first and last line of a run of new or changed lines.
---@return { ranges: [integer, integer][], count: integer }
M.between = function(old, new)
  local ranges, count = {}, 0
  for _, hunk in ipairs(vim.text.diff(text(old), text(new), { result_type = "indices" })) do
    local removed, first, added = hunk[2], hunk[3], hunk[4]
    if added > 0 then
      table.insert(ranges, { first, first + added - 1 })
    end
    count = count + math.max(removed, added)
  end
  return { ranges = ranges, count = count }
end

---@return string?
M.notice = function(count)
  if count == 0 then
    return nil
  end
  return ("reloaded: %d %s changed on disk"):format(count, count == 1 and "line" or "lines")
end

return M

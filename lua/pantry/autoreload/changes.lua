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

local describe = function(file)
  return ("%s (%d %s)"):format(file.name, file.count, file.count == 1 and "line" or "lines")
end

--- One line that fits in width columns.
---@param files { name: string, count: integer }[]
---@return string
M.notice = function(files, width)
  local names = vim.tbl_map(describe, files)
  for shown = #names, 1, -1 do
    local rest = #names - shown
    local line = "reloaded "
      .. table.concat(names, ", ", 1, shown)
      .. (rest > 0 and (" and %d more"):format(rest) or "")
    if vim.api.nvim_strwidth(line) <= width then
      return line
    end
  end
  return ("reloaded %d %s"):format(#names, #names == 1 and "file" or "files"):sub(1, width)
end

return M

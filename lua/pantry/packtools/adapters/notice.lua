local M = {}

local line_of = function(problem)
  local parts = { "packtools:" }
  if problem.plugin then
    parts[#parts + 1] = problem.plugin .. ":"
  end
  parts[#parts + 1] = problem.field
  parts[#parts + 1] = problem.message
  return table.concat(parts, " ")
end

M.new = function()
  local notice = {}
  local shown = {}

  notice.problems = function(problems)
    local lines = {}
    for _, problem in ipairs(problems) do
      local line = line_of(problem)
      if not shown[line] then
        shown[line] = true
        lines[#lines + 1] = line
      end
    end
    if #lines > 0 then
      vim.notify(table.concat(lines, "\n"), vim.log.levels.ERROR)
    end
  end

  notice.problem = function(problem)
    notice.problems({ problem })
  end

  return notice
end

return M

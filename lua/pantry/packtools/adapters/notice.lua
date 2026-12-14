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

M.problems = function(problems)
  local lines = vim.tbl_map(line_of, problems)
  if #lines > 0 then
    vim.notify(table.concat(lines, "\n"), vim.log.levels.ERROR)
  end
end

M.problem = function(problem)
  M.problems({ problem })
end

return M

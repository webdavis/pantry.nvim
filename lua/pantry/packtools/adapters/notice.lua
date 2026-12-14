local M = {}

M.problem = function(problem)
  local line = problem.plugin .. ": " .. problem.field .. " " .. problem.message
  vim.notify("packtools: " .. line, vim.log.levels.ERROR)
end

return M

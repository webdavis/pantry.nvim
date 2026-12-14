local M = {}

M.new = function(ports, report)
  local health = {}

  health.health = function()
    local rows = vim.list_extend({}, ports.problems())
    for _, row in ipairs(report.list()) do
      if row.state == "missing" then
        rows[#rows + 1] = { plugin = row.name, field = "install", message = "is not installed" }
      elseif row.state == "unlisted" then
        rows[#rows + 1] = { plugin = row.name, field = "list", message = "is installed but no longer in the list" }
      elseif row.state == "local" and not ports.exists(row.source) then
        rows[#rows + 1] = { plugin = row.name, field = "dir", message = row.source .. " does not exist" }
      end
    end
    return rows
  end

  return health
end

return M

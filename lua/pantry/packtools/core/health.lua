local M = {}

M.new = function(ports, report, plugins)
  local health = {}

  local drifted = function(rows)
    local disk = plugins.revisions()
    for name, lock in vim.spairs(plugins.locked()) do
      if disk[name] == nil then
        rows[#rows + 1] =
          { plugin = name, field = "lock", message = "cannot be checked, as no revision on disk is known" }
      elseif disk[name] ~= lock then
        rows[#rows + 1] = {
          plugin = name,
          field = "lock",
          message = ("is at %s, but the lock file says %s"):format(disk[name], lock),
        }
      end
    end
  end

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
    drifted(rows)
    return rows
  end

  return health
end

return M

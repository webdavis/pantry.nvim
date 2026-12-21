local M = {}

M.new = function(ports, report, plugins)
  local health = {}

  local drifted = function(rows, installed)
    for name, lock in vim.spairs(plugins.locked()) do
      local disk = installed[name] and installed[name].rev
      if disk == nil then
        rows[#rows + 1] =
          { plugin = name, field = "lock", message = "cannot be checked, as no revision on disk is known" }
      elseif disk ~= lock then
        rows[#rows + 1] = {
          plugin = name,
          field = "lock",
          message = ("is at %s, but the lock file says %s"):format(disk, lock),
        }
      end
    end
  end

  health.health = function()
    local installed, order = plugins.installed()
    local rows = vim.list_extend({}, ports.problems())
    for _, row in ipairs(report.list(installed, order)) do
      if row.state == "missing" then
        rows[#rows + 1] = { plugin = row.name, field = "install", message = "is not installed" }
      elseif row.state == "unlisted" then
        rows[#rows + 1] = { plugin = row.name, field = "list", message = "is installed but no longer in the list" }
      elseif row.state == "local" and not ports.exists(row.source) then
        rows[#rows + 1] = { plugin = row.name, field = "dir", message = row.source .. " does not exist" }
      end
      if row["local"] then
        local message = "loads from " .. row["local"]
        rows[#rows + 1] =
          { plugin = row.name, field = "local", message = message, info = true, ["local"] = row["local"] }
      end
    end
    drifted(rows, installed)
    local locked = ports.lock()
    for _, entry in ipairs(ports.entries()) do
      local src = locked[entry.name]
      if entry.src and src and src ~= entry.src then
        rows[#rows + 1] =
          { plugin = entry.name, field = "src", message = ("installs from %s, as the lock file says"):format(src) }
      end
      if entry.hold then
        local message = ("is held at %s: %s"):format(tostring(entry.version), entry.hold)
        rows[#rows + 1] = { plugin = entry.name, field = "hold", message = message, info = true }
      end
    end
    return rows
  end

  return health
end

return M

local M = {}

M.new = function(ports, plugins)
  local changes = {}

  local changed = function(run)
    local before = plugins.revisions()
    run()
    local after = plugins.revisions()
    local rows = {}
    for name, rev in vim.spairs(after) do
      if before[name] and before[name] ~= rev then
        rows[#rows + 1] = { plugin = name, from = before[name], to = rev }
      end
    end
    return rows
  end

  changes.update = function(wanted)
    return changed(function()
      ports.pack.update(wanted, { force = true })
    end)
  end

  changes.restore = function()
    return changed(function()
      ports.pack.update(nil, { force = true, offline = true, target = "lockfile" })
    end)
  end

  changes.delete = function()
    local inactive = vim.tbl_filter(function(plugin)
      return not plugin.active
    end, plugins.unlisted())
    local gone = vim.tbl_map(function(plugin)
      return plugin.spec.name
    end, inactive)
    if #gone > 0 then
      ports.pack.del(gone)
    end
    return vim.tbl_map(function(name)
      return { plugin = name }
    end, gone)
  end

  return changes
end

return M

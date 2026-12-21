local wait = require("pantry.packtools.core.wait")

local M = {}

local failed = function(rows, ok, failure)
  if ok then
    return rows
  end
  local before = #rows
  for plugin, message in tostring(failure):gmatch("`([^`\n]+)`:\n([^\n]+)") do
    rows[#rows + 1] = { plugin = plugin, message = message }
  end
  if #rows == before then
    rows[#rows + 1] = { plugin = "all plugins", message = tostring(failure) }
  end
  return rows
end

M.new = function(ports, plugins)
  local changes = {}

  local changed = function(run)
    local before = plugins.revisions()
    local ok, failure = pcall(run)
    local after = plugins.revisions()
    local rows = {}
    for name, rev in vim.spairs(after) do
      if before[name] and before[name] ~= rev then
        rows[#rows + 1] = { plugin = name, from = before[name], to = rev }
      end
    end
    return failed(rows, ok, failure)
  end

  local waiting = function()
    local unfinished = ports.session.unfinished
    return unfinished
      and {
        {
          plugin = unfinished.plugin,
          message = ("restart Neovim to finish %s %s"):format(unfinished.doing, unfinished.plugin),
        },
      }
  end

  changes.update = function(wanted)
    if waiting() then
      return waiting()
    end
    local rows = ports.wait_days and wait.apply(ports, changed, wanted)
      or changed(function()
        ports.pack.update(wanted, { force = true })
      end)
    local updates = ports.updates.read()
    for _, row in ipairs(rows) do
      if row.to then
        updates[row.plugin] = { from = row.from, to = row.to }
        ports.session.unfinished = row.restart and { plugin = row.plugin, doing = "updating" }
          or ports.session.unfinished
      end
    end
    ports.updates.write(updates)
    return rows
  end

  changes.undo = function(name)
    if waiting() then
      return waiting()
    end
    local updates = ports.updates.read()
    local last = updates[name]
    if not last then
      return { { plugin = name, message = "has no update to undo" } }
    end
    local rows = changed(function()
      ports.revert(name, last.from)
    end)
    for _, row in ipairs(rows) do
      row.restart = row.to and true or nil
      ports.session.unfinished = row.to and { plugin = name, doing = "undoing" } or ports.session.unfinished
    end
    updates[name] = nil
    ports.updates.write(updates)
    return rows
  end

  local off_lock = function()
    local disk, rows = plugins.revisions(), {}
    for name, rev in vim.spairs(plugins.locked()) do
      if disk[name] ~= nil and disk[name] ~= rev then
        rows[#rows + 1] = { plugin = name, message = ("is at %s, but the lock file says %s"):format(disk[name], rev) }
      end
    end
    return rows
  end

  changes.restore = function()
    if waiting() then
      return waiting()
    end
    local rows = changed(function()
      ports.pack.update(nil, { force = true, offline = true, target = "lockfile" })
    end)
    local unfetched = vim.tbl_map(function(row)
      return row.plugin
    end, off_lock())
    if #unfetched == 0 then
      return rows
    end
    vim.list_extend(
      rows,
      changed(function()
        ports.pack.update(unfetched, { force = true, target = "lockfile" })
      end)
    )
    return vim.list_extend(rows, off_lock())
  end

  changes.clean = function()
    if waiting() then
      return waiting()
    end
    if #ports.problems() > 0 then
      return { { plugin = "all plugins", message = "the plugin list has problems, so nothing was cleaned" } }
    end
    local inactive = vim.tbl_filter(function(plugin)
      return not plugin.active
    end, plugins.unlisted(plugins.installed()))
    local gone = vim.tbl_map(function(plugin)
      return plugin.spec.name
    end, inactive)
    if #gone == 0 then
      return {}
    end
    local ok, failure = pcall(ports.pack.del, gone)
    local left = ok and {} or plugins.installed()
    local rows = {}
    for _, name in ipairs(gone) do
      if not left[name] then
        rows[#rows + 1] = { plugin = name }
      end
    end
    return failed(rows, ok, failure)
  end

  return changes
end

return M

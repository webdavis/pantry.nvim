local M = {}

local names = function(value)
  return type(value) == "table" and table.concat(value, ",") or value
end

local when_of = function(when)
  if type(when) ~= "table" then
    return when
  end
  return when.pattern and names(when.event) .. " " .. names(when.pattern) or names(when.event)
end

M.new = function(ports)
  local actions = {}

  local installed = function()
    local by_name, order = {}, {}
    for _, plugin in ipairs(ports.pack.get(nil, { info = false })) do
      by_name[plugin.spec.name] = plugin
      order[#order + 1] = plugin.spec.name
    end
    return by_name, order
  end

  local revisions = function()
    local revs = {}
    for name, plugin in pairs((installed())) do
      revs[name] = plugin.rev
    end
    return revs
  end

  local loaded = function()
    local seen = {}
    for _, record in ipairs(ports.records.slowest()) do
      seen[record.plugin] = true
    end
    return seen
  end

  local unlisted = function()
    local by_name, order = installed()
    local listed = {}
    for _, entry in ipairs(ports.entries()) do
      listed[entry.name] = true
    end
    local left = {}
    for _, name in ipairs(order) do
      if not listed[name] then
        left[#left + 1] = by_name[name]
      end
    end
    return left
  end

  actions.list = function()
    local by_name = installed()
    local done = loaded()
    local rows = {}
    for _, entry in ipairs(ports.entries()) do
      local plugin = by_name[entry.name]
      local row = { name = entry.name, when = when_of(entry.when), loaded = done[entry.name] == true }
      if entry.dir then
        row.state, row.source = "local", entry.dir
      elseif plugin then
        row.state, row.source, row.version = "installed", entry.src, plugin.rev
      else
        row.state, row.source, row.version = "missing", entry.src, entry.version
      end
      rows[#rows + 1] = row
    end
    for _, plugin in ipairs(unlisted()) do
      rows[#rows + 1] = {
        name = plugin.spec.name,
        state = "unlisted",
        version = plugin.rev,
        source = plugin.spec.src,
        loaded = done[plugin.spec.name] == true,
      }
    end
    return rows
  end

  actions.times = function()
    return vim.tbl_map(function(record)
      return { plugin = record.plugin, ms = record.took / 1e6, why = record.why }
    end, ports.records.slowest())
  end

  local changed = function(run)
    local before = revisions()
    run()
    local after = revisions()
    local rows = {}
    for name, rev in vim.spairs(after) do
      if before[name] and before[name] ~= rev then
        rows[#rows + 1] = { plugin = name, from = before[name], to = rev }
      end
    end
    return rows
  end

  actions.update = function(wanted)
    return changed(function()
      ports.pack.update(wanted, { force = true })
    end)
  end

  actions.restore = function()
    return changed(function()
      ports.pack.update(nil, { force = true, target = "lockfile" })
    end)
  end

  actions.delete = function()
    local gone = vim.tbl_map(function(plugin)
      return plugin.spec.name
    end, unlisted())
    if #gone > 0 then
      ports.pack.del(gone)
    end
    return vim.tbl_map(function(name)
      return { plugin = name }
    end, gone)
  end

  actions.health = function()
    local rows = vim.list_extend({}, ports.problems())
    for _, row in ipairs(actions.list()) do
      if row.state == "missing" then
        rows[#rows + 1] = { plugin = row.name, field = "install", message = "is not installed" }
      elseif row.state == "unlisted" then
        rows[#rows + 1] = { plugin = row.name, field = "list", message = "is installed but no longer in the list" }
      end
    end
    return rows
  end

  actions.log = ports.log

  return actions
end

return M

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

M.new = function(ports, plugins)
  local report = {}

  local loaded = function()
    local seen = {}
    for _, record in ipairs(ports.records.slowest()) do
      seen[record.plugin] = true
    end
    return seen
  end

  report.list = function(by_name, order)
    if not by_name then
      by_name, order = plugins.installed()
    end
    local done = loaded()
    local rows, chosen = {}, ports.locals.read()
    for _, entry in ipairs(ports.entries()) do
      local plugin = by_name[entry.name]
      local row =
        { name = entry.name, when = when_of(entry.when), loaded = done[entry.name] == true, hold = entry.hold }
      if entry.dir then
        row.state, row.source = "local", entry.dir
        row["local"] = chosen[entry.name] == entry.dir and entry.dir or nil
      elseif plugin and ports.exists(plugin.path) then
        row.state, row.source, row.version = "installed", entry.src, plugin.rev
      else
        row.state, row.source, row.version = "missing", entry.src, entry.version
      end
      rows[#rows + 1] = row
    end
    for _, plugin in ipairs(plugins.unlisted(by_name, order)) do
      rows[#rows + 1] = {
        name = plugin.spec.name,
        state = plugin.active and "outside" or "unlisted",
        version = plugin.rev,
        source = plugin.spec.src,
        loaded = done[plugin.spec.name] == true,
      }
    end
    return rows
  end

  report.times = function()
    return vim.tbl_map(function(record)
      return { plugin = record.plugin, ms = record.took / 1e6, why = record.why }
    end, ports.records.slowest())
  end

  report.log = ports.log

  return report
end

return M

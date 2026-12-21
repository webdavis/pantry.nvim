return function(ports)
  return function(days)
    local since = ports.now() - (days or 30) * 86400
    local loaded_now = {}
    for _, record in ipairs(ports.records.slowest()) do
      loaded_now[record.plugin] = true
    end
    local last = ports.last_loaded.read()
    local rows = {}
    for _, entry in ipairs(ports.entries()) do
      local at = last[entry.name]
      if not loaded_now[entry.name] and (at == nil or at < since) then
        rows[#rows + 1] = { plugin = entry.name, last_loaded = at }
      end
    end
    return rows
  end
end

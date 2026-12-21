return function(ports)
  return function()
    local rows, total = {}, 0
    for _, plugin in ipairs(ports.pack.get(nil, { info = false })) do
      local bytes = ports.bytes(plugin.path)
      rows[#rows + 1] = { plugin = plugin.spec.name, bytes = bytes }
      total = total + bytes
    end
    table.sort(rows, function(a, b)
      return a.bytes > b.bytes or (a.bytes == b.bytes and a.plugin < b.plugin)
    end)
    rows[#rows + 1] = { plugin = "total", bytes = total }
    return rows
  end
end

return function(ports)
  return function()
    local files = ports.setup_files()
    if not files then
      return {}
    end
    local has_file = {}
    for _, name in ipairs(files) do
      has_file[name] = true
    end
    local rows = {}
    for _, entry in ipairs(ports.entries()) do
      if not entry.setup and not has_file[entry.name] then
        rows[#rows + 1] = { plugin = entry.name, message = "has no setup hook or setup file" }
      end
    end
    return rows
  end
end

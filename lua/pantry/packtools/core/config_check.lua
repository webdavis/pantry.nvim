local stem = function(name)
  local lower = name:lower()
  return (lower:gsub("^n?vim%-", ""):gsub("%.n?vim$", ""):gsub("%.lua$", ""):gsub("%.", "-"))
end

return function(ports)
  return function()
    local files = ports.setup_files()
    if not files then
      return {}
    end
    local has_file = {}
    for _, name in ipairs(files) do
      has_file[stem(name)] = true
    end
    local rows, listed = {}, {}
    for _, entry in ipairs(ports.entries()) do
      listed[stem(entry.name)] = true
      if not entry.setup and not has_file[stem(entry.name)] then
        rows[#rows + 1] = { plugin = entry.name, message = "has no setup hook or setup file", info = true }
      end
    end
    local owned = function(file)
      for plugin in pairs(listed) do
        if file == plugin or vim.startswith(file, plugin .. "-") then
          return true
        end
      end
    end
    for _, name in ipairs(files) do
      if not owned(stem(name)) and not vim.tbl_contains(ports.setup_ignore or {}, name) then
        rows[#rows + 1] = { plugin = name, message = "has a setup file but is not in the plugin list" }
      end
    end
    return rows
  end
end

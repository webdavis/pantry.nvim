return function(read, config)
  local owned
  local build = function()
    owned = {}
    for _, record in ipairs(read()) do
      owned[record.name] = record.file ~= nil and not vim.startswith(record.file, config)
    end
  end
  return function(name)
    if not owned or owned[name] == nil then
      build()
    end
    return owned[name] == true
  end
end

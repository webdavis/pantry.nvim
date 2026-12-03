return function(report)
  local files = {}
  for _, command in pairs(report) do
    for source, data in pairs(command.coverage or {}) do
      local lines = files[source] or {}
      files[source] = lines
      for line, hits in pairs(data.lines or data) do
        if type(hits) == "number" then
          lines[line] = lines[line] or hits > 0
        end
      end
    end
  end
  return files
end

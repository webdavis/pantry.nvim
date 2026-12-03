return function(report)
  local files = {}
  for _, export in ipairs(report.data or {}) do
    for _, file in ipairs(export.files or {}) do
      local lines = files[file.filename] or {}
      files[file.filename] = lines
      local segments = file.segments
      local index, open = 1, nil
      for line = segments[1] and segments[1][1] or 1, segments[#segments] and segments[#segments][1] or 0 do
        local first = segments[index]
        local wrapped = open and open[4]
        local starts = false
        local reached = open and open[3] > 0 or false
        while segments[index] and segments[index][1] == line do
          local segment = segments[index]
          if segment[4] and segment[5] then
            starts = true
            reached = reached or not segment[6] and segment[3] > 0
          end
          open = segment
          index = index + 1
        end
        local skipped = first and first[1] == line and first[5] and not first[4]
        if starts or wrapped and not skipped then
          lines[line] = lines[line] or reached
        end
      end
    end
  end
  return files
end

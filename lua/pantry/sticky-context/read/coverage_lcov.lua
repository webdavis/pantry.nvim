return function(text)
  local files, lines = {}, nil
  for row in text:gmatch("[^\r\n]+") do
    local source = row:match("^SF:(.+)$")
    if source then
      if lines then
        return nil
      end
      lines = files[source] or {}
      files[source] = lines
    elseif row == "end_of_record" then
      lines = nil
    elseif lines then
      local line, hits = row:match("^DA:(%d+),(%d+)[,]?[^,]*$")
      if line then
        line = tonumber(line)
        lines[line] = lines[line] or tonumber(hits) > 0
      end
    end
  end
  if not lines then
    return files
  end
end

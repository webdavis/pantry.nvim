return function(text)
  local files, blocks = {}, {}
  for row in text:gmatch("[^\r\n]+") do
    local source, line, span, statements, hits = row:match("^(.+):((%d+)%.%d+,%d+%.%d+) (%d+) (%d+)$")
    if source then
      span, line = line, tonumber(span)
      local where = source .. ":" .. span
      local previous = blocks[where]
      local reached = tonumber(hits) > 0
      if not previous or reached and previous == "missed" then
        local lines = files[source] or {}
        files[source] = lines
        local counts = lines[line] or { covered = 0, total = 0 }
        lines[line] = counts
        statements = tonumber(statements)
        if not previous then
          counts.total = counts.total + statements
        end
        if reached then
          counts.covered = counts.covered + statements
        end
        blocks[where] = reached and "reached" or "missed"
      end
    end
  end
  return files
end

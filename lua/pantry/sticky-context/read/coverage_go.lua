return function(text)
  local files, blocks = {}, {}
  for row in text:gmatch("[^\r\n]+") do
    local source, span, first, start, last, finish, statements, hits =
      row:match("^(.+):((%d+)%.(%d+),(%d+)%.(%d+)) (%d+) (%d+)$")
    if source then
      local key = source .. ":" .. span
      local block = blocks[key]
      local reached = tonumber(hits) > 0
      if block then
        block.reached = block.reached or reached
      else
        block = {
          first = tonumber(first),
          start = tonumber(start),
          last = tonumber(last),
          finish = tonumber(finish),
          statements = tonumber(statements),
          reached = reached,
        }
        blocks[key] = block
        local file = files[source] or {}
        files[source] = file
        file[#file + 1] = block
      end
    end
  end
  return files
end

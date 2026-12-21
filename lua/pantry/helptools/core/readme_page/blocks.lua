local M = {}

M.code = function(line, state)
  local language = line:match("^%s*```%s*(%S*)")
  if language then
    state.fenced = not state.fenced
    return { state.fenced and ">" .. language or "<" }
  end
  return { line == "" and "" or "    " .. line }
end

M.uncommented = function(line, state)
  local kept, at = {}, 1
  while at <= #line do
    if state.commenting then
      local close = line:find("-->", at, true)
      if not close then
        break
      end
      state.commenting, at = false, close + 3
    else
      local open = line:find("<!--", at, true)
      kept[#kept + 1] = line:sub(at, (open or 0) - 1)
      if not open then
        break
      end
      state.commenting, at = true, open + 4
    end
  end
  return table.concat(kept)
end

return M

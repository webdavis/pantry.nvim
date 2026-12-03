local M = {}

local cells = vim.fn.strdisplaywidth

local tail = function(text, room)
  local kept = text
  while kept ~= "" and cells(kept) > room do
    kept = vim.fn.strcharpart(kept, 1)
  end
  return kept
end

M.left = function(text, room)
  if cells(text) <= room then
    return text
  elseif room < 1 then
    return ""
  end
  return "…" .. tail(text, room - 1)
end

M.right = function(text, room)
  if cells(text) <= room then
    return text
  elseif room < 1 then
    return ""
  end
  local kept = text
  while cells(kept) > room - 1 do
    kept = vim.fn.strcharpart(kept, 0, vim.fn.strchars(kept) - 1)
  end
  return kept .. "…"
end

M.path = function(directory, name, room)
  if cells(directory .. name) <= room then
    return directory, name
  elseif room < 1 then
    return "", ""
  end
  local left = room - cells(name)
  if directory == "" then
    return "", M.left(name, room)
  elseif left < 1 then
    return "…", tail(name, room - 1)
  end
  return M.left(directory, left), name
end

M.segments = function(segments, room)
  local kept, used = {}, 0
  for _, segment in ipairs(segments) do
    local width = cells(segment[1])
    if used + width > room then
      local cut = vim.deepcopy(segment)
      cut[1] = M.right(segment[1], room - used)
      if cut[1] ~= "" then
        table.insert(kept, cut)
      end
      return kept
    end
    table.insert(kept, segment)
    used = used + width
  end
  return kept
end

return M

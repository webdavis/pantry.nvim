local M = {}

M.width = function(line)
  return #line:gsub("[\128-\191]", "")
end

M.clip = function(line, width)
  if M.width(line) <= width then
    return line
  end
  local kept = ""
  for char in line:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    if M.width(kept) + 1 >= width then
      break
    end
    kept = kept .. char
  end
  return kept .. "…"
end

M.spread = function(left, right, width)
  local room = width - M.width(left) - M.width(right)
  if right == "" or room < 1 then
    return M.clip(left, width)
  end
  return left .. (" "):rep(room) .. right
end

-- A styled line is a list of chunks, each { text, highlight group or nil }.
M.plain = function(chunks)
  local parts = {}
  for _, chunk in ipairs(chunks) do
    parts[#parts + 1] = chunk[1]
  end
  return table.concat(parts)
end

M.clip_chunks = function(chunks, width)
  local kept, used = {}, 0
  for _, chunk in ipairs(chunks) do
    local size = M.width(chunk[1])
    if used + size > width then
      if width - used > 0 then
        kept[#kept + 1] = { M.clip(chunk[1], width - used), chunk[2] }
      end
      return kept
    end
    kept[#kept + 1] = chunk
    used = used + size
  end
  return kept
end

-- Puts right at the right edge of width. Left gives way first, then right goes.
M.row = function(left, right, width)
  local right_width = M.width(M.plain(right))
  if right_width == 0 or right_width + 2 > width then
    return M.clip_chunks(left, width)
  end
  left = M.clip_chunks(left, width - right_width - 2)
  local gap = width - M.width(M.plain(left)) - right_width
  return vim.list_extend(vim.list_extend(left, { { (" "):rep(gap) } }), right)
end

return M

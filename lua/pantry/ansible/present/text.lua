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

return M

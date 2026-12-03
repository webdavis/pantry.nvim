local M = {}

local label = function(field)
  return field and field ~= "" and " " .. field or ""
end

M.lines = function(entry, time)
  local prefix = (time or "--:--:--") .. label(entry.level) .. label(entry.kind) .. " "
  local lines = {}
  local start = 1
  local msg = entry.msg
  while true do
    local newline = msg:find("\n", start, true)
    if not newline then
      lines[#lines + 1] = prefix .. msg:sub(start)
      return lines
    end
    lines[#lines + 1] = prefix .. msg:sub(start, newline - 1)
    if start == 1 then
      prefix = (" "):rep(#prefix)
    end
    start = newline + 1
  end
end

return M

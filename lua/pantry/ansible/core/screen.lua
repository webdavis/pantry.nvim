local M = {}

M.shows_play = function(lines)
  for _, line in ipairs(lines) do
    if line:match("^PLAY %[") then
      return true
    end
  end
  return false
end

M.asks_password = function(line)
  return line:lower():match("pass[a-z]*[^:]*:%s*$") ~= nil
end

return M

local M = {}

M.shows_play = function(lines)
  for _, line in ipairs(lines) do
    if line:match("^PLAY %[") then
      return true
    end
  end
  return false
end

return M

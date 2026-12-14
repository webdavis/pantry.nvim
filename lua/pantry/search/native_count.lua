local M = {}

M.new = function(options)
  local added = false
  local count = {}

  count.hide = function(hide)
    local hidden = options.shortmess:find("S", 1, true) ~= nil
    if hide and not hidden then
      options.shortmess = options.shortmess .. "S"
      added = true
    elseif not hide and added then
      options.shortmess = options.shortmess:gsub("S", "")
      added = false
    end
  end

  return count
end

return M

local M = {}
local yaml_pattern = ".*%.[y]a?ml"

M.new = function(filetype, detect)
  local function dispatch(...)
    if detect then
      return detect(...)
    end
  end
  -- Leave the extension slots untouched so detection can fall through on disable.
  filetype.add({ pattern = { [yaml_pattern] = dispatch } })
  return function()
    detect = nil
  end
end

return M

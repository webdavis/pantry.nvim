local M = {}
local priority = 100
-- Other plugins use ".*" as their match-all key, and a shared key would replace one of them.
local any_name = ".-"

M.is_yaml = function(path)
  return path:find("%.[y]a?ml$") ~= nil
end

M.new = function(filetype, detect)
  local function dispatch(...)
    if detect then
      return detect(...)
    end
  end
  -- Leave the extension slots untouched so detection can fall through on disable.
  filetype.add({ pattern = { [any_name] = { dispatch, { priority = priority } } } })
  return function()
    detect = nil
  end
end

return M

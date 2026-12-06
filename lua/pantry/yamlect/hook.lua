local M = {}
local yaml_suffix = "%.[y]a?ml"
local yaml_pattern = ".*" .. yaml_suffix
local yaml_at_end = yaml_suffix .. "$"

M.is_yaml = function(path)
  return path:find(yaml_at_end) ~= nil
end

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

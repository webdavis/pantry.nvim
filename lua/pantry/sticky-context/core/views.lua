local M = {}

local DEFINITIONS = { class = true, ["function"] = true, key = true, section = true }

M.show = function(chain, view)
  if view == "everything" then
    return chain
  end
  local shown = {}
  for _, scope in ipairs(chain) do
    if DEFINITIONS[scope.kind] then
      shown[#shown + 1] = scope
    end
  end
  return shown
end

return M

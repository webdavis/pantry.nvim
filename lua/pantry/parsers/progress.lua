local M = {}

local silent = function() end

M.new = function(deps)
  return function()
    if deps.enabled == false then
      return silent
    end
    local id
    return function(text, status, percent)
      id = deps.echo({ { text } }, true, {
        id = id,
        kind = "progress",
        source = "pantry.parsers",
        status = status,
        percent = percent,
      })
    end
  end
end

return M

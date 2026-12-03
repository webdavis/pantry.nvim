local M = {}

local silent = function() end

M.new = function(deps)
  return function()
    if deps.enabled == false then
      return silent
    end
    local id
    local echoing, pending
    return function(text, status, percent)
      if echoing then
        pending = { text, status, percent }
        return
      end
      echoing = true
      while true do
        id = deps.echo({ { text } }, true, {
          id = id,
          kind = "progress",
          source = "pantry.parsers",
          status = status,
          percent = percent,
        })
        if not pending then
          break
        end
        text, status, percent = unpack(pending)
        pending = nil
      end
      echoing = false
    end
  end
end

return M

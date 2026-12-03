local matches = require("pantry.sticky-context.core.search_matches")

local TIMEOUT_MS = 10

local M = {}

M.new = function(deps)
  return function(win, block)
    local pattern = deps.pattern()
    if not pattern then
      return
    end
    return deps.win_call(win, function()
      local inside, total = 0, 0
      local started = deps.now()
      local ok, result = pcall(deps.search, pattern, "cnw", 0, TIMEOUT_MS, function()
        inside, total = matches.add(block, deps.line("."), inside, total)
        return true
      end)
      if ok and result == 0 and deps.now() - started < TIMEOUT_MS * 1e6 then
        return matches.result(inside, total)
      end
    end)
  end
end

return M

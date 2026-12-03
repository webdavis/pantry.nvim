local pins = require("pantry.sticky-context.core.pins")

local M = {}

M.contains = function(block, line)
  return line >= block.line and line <= block.last
end

M.worth_pinning = function(chain, cursor_line)
  local kept = {}
  for _, scope in ipairs(chain) do
    if scope.line < cursor_line and scope.text:find("[%w_]") then
      local previous = kept[#kept]
      if not previous or previous.line ~= scope.line then
        kept[#kept + 1] = scope
      elseif pins.priority(scope) > pins.priority(previous) then
        kept[#kept] = scope
      end
    end
  end
  return kept
end

return M

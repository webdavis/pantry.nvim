local M = {}

M.contains = function(block, line)
  return line >= block.line and line <= block.last
end

M.worth_pinning = function(chain, cursor_line)
  local kept = {}
  for _, scope in ipairs(chain) do
    if
      scope.line < cursor_line
      and (not kept[#kept] or kept[#kept].line ~= scope.line)
      and scope.text:find("[%w_]")
    then
      kept[#kept + 1] = scope
    end
  end
  return kept
end

return M

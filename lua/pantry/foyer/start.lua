local M = {}

M.is_bare = function(state)
  local is_empty = state.name == "" and #state.lines == 1 and state.lines[1] == ""
  return state.arguments == 0 and is_empty and not state.stdin and state.reason ~= "restart"
end

return M

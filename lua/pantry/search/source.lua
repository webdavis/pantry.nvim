local M = {}

M.typing = function(state)
  return (state.cmdtype == "/" or state.cmdtype == "?") and state.incsearch and state.cmdline ~= ""
end

M.pattern = function(state, opts)
  if M.typing(state) and opts.preview == false then
    return nil
  end
  if state.hlsearch == 1 and state.last ~= "" then
    return state.last
  end
end

return M

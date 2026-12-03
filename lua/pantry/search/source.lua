local M = {}

M.pattern = function(state, opts)
  local typing = (state.cmdtype == "/" or state.cmdtype == "?") and state.incsearch and state.cmdline ~= ""
  if typing and opts.preview == false then
    return nil
  end
  if state.hlsearch == 1 and state.last ~= "" then
    return state.last
  end
end

return M

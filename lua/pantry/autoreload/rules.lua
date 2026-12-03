local M = {}

M.action = function(awaited, modified, autoread, lost, native)
  if awaited and not modified and autoread then
    return "edit"
  end
  if awaited or lost or not native then
    return "checktime"
  end
end

return M

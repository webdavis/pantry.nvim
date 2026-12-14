local M = {}

M.folders = function(entry, starting)
  if starting then
    return {}
  end
  if entry.dir then
    return { "plugin", "after/plugin", "ftdetect" }
  end
  return { "after/plugin", "ftdetect" }
end

return M

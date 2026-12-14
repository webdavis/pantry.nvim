local M = {}

M.folders = function(entry, starting)
  if starting then
    return {}
  end
  return { "plugin", "after/plugin" }
end

M.detects = function(entry, starting)
  return not (starting and entry.when == "startup")
end

return M

local M = {}

local needed_now = { command = true, asked = true, files = true }

M.folders = function(entry, starting, why)
  if starting and not needed_now[why] then
    return {}
  end
  if why == "files" and not starting then
    return {}
  end
  return { "plugin", "after/plugin" }
end

-- What loads during init has its ftdetect read by Neovim's own `filetype on` at the end of startup.
M.detects = function(entry, starting, screen)
  local during_init = entry.when == "startup" or (entry.when == "late" and not screen)
  return not (starting and during_init)
end

return M

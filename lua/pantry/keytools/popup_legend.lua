local M = {}

M.of = function(label)
  local named = function(key, word)
    local shown = label(key)
    return shown == key and word or shown
  end
  return {
    { " " },
    { named("<Esc>", "esc"), "KeytoolsRare" },
    { " close   ", "KeytoolsFaint" },
    { named("<BS>", "backspace"), "KeytoolsRare" },
    { " back", "KeytoolsFaint" },
  }
end

return M

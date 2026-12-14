local M = {}

local defaults = {
  space = "␣",
  cr = "↵",
  tab = "⇥",
  bs = "⌫",
  esc = "⎋",
  ["c-"] = "⌃",
  ["m-"] = "⌥",
  ["a-"] = "⌥",
  ["s-"] = "⇧",
  ["d-"] = "⌘",
}

M.new = function(given)
  if not given then
    return function(key)
      return key
    end
  end
  local symbols = vim.tbl_extend("force", {}, defaults)
  for name, text in pairs(type(given) == "table" and given or {}) do
    symbols[name:lower()] = text
  end
  return function(key)
    local name = key:match("^<(.+)>$")
    if not name then
      return key
    end
    local chord = ""
    local modifier, rest = name:match("^(%a%-)(.+)$")
    while modifier and symbols[modifier:lower()] do
      chord, name = chord .. symbols[modifier:lower()], rest
      modifier, rest = name:match("^(%a%-)(.+)$")
    end
    local shown = symbols[name:lower()] or (chord ~= "" and name)
    return shown and chord .. shown or key
  end
end

return M

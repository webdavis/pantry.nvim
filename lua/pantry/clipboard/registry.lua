local M = {}

local groups = { "text", "paths", "git", "code", "diagnostics", "state", "url" }

local named = function()
  local copies = {}
  for _, group in ipairs(groups) do
    copies = vim.tbl_extend("error", copies, require("pantry.clipboard." .. group))
  end
  return copies
end

M.has = function(name)
  return named()[name] ~= nil
end

M.find = function(what)
  if type(what) == "function" then
    return { text = what }
  end
  return named()[what] or error(('pantry.clipboard: no copy is named "%s"'):format(what))
end

M.resolve = function(keys)
  local copies = named()
  local resolved = {}
  for lhs, what in pairs(keys or {}) do
    resolved[lhs] = type(what) == "table" and what or copies[what]
  end
  return resolved
end

return M

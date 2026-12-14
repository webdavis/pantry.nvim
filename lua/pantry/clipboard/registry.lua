local M = {}

local groups = { "text", "paths", "git", "code", "diagnostics", "state", "url" }

local named = function()
  local copies = {}
  for _, group in ipairs(groups) do
    for name, copy in pairs(require("pantry.clipboard." .. group)) do
      assert(not copies[name], name)
      copies[name] = vim.tbl_extend("force", copy, { label = name:gsub("_", " ") })
    end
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

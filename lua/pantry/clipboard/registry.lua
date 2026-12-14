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

local OPERATOR = { desc = "Copy a motion", mode = "n", operator = true }

local mappable = function()
  return vim.tbl_extend("error", named(), { operator = OPERATOR })
end

M.has = function(name)
  return mappable()[name] ~= nil
end

M.find = function(what)
  if type(what) == "function" then
    return { text = what }
  end
  return named()[what] or error(('pantry.clipboard: no copy is named "%s"'):format(what))
end

M.listed = function(what)
  if type(what) == "table" and vim.islist(what) and #what > 0 then
    return what
  end
  return { what }
end

local resolve_list = function(copies, what)
  return vim.tbl_map(function(each)
    return type(each) == "table" and each or copies[each]
  end, M.listed(what))
end

M.resolve = function(keys)
  local copies = mappable()
  local resolved = {}
  for lhs, what in pairs(keys or {}) do
    resolved[lhs] = resolve_list(copies, what)
  end
  return resolved
end

local COVERED = { v = { "x", "s" }, [""] = { "n", "x", "s", "o" }, ["!"] = { "i", "c" } }

M.shared_mode = function(what)
  local seen = {}
  for _, copy in ipairs(resolve_list(mappable(), what)) do
    local modes = copy.mode or "n"
    for _, written in ipairs(type(modes) == "table" and modes or { modes }) do
      for _, mode in ipairs(COVERED[written] or { written }) do
        if seen[mode] then
          return mode
        end
        seen[mode] = true
      end
    end
  end
end

return M

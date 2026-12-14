local usage = require("pantry.keytools.core.usage")

local M = {}

M.read = function(path)
  local file = io.open(path, "r")
  if not file then
    return {}
  end
  local text = file:read("*a")
  file:close()
  local ok, counts = pcall(vim.json.decode, text)
  return ok and type(counts) == "table" and not vim.islist(counts) and counts or {}
end

-- A rename replaces the file whole, so a reader never sees half of it.
M.write = function(path, fresh, today, days)
  pcall(vim.fn.mkdir, vim.fs.dirname(path), "p")
  local temporary = ("%s.%d.tmp"):format(path, vim.uv.os_getpid())
  local file = io.open(temporary, "w")
  if not file then
    return false
  end
  local written = file:write(vim.json.encode(usage.trimmed(usage.merged(M.read(path), fresh), today, days)))
  file:close()
  if written and vim.uv.fs_rename(temporary, path) then
    return true
  end
  os.remove(temporary)
  return false
end

return M

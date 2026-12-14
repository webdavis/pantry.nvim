local usage = require("pantry.keytools.usage")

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
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local temporary = ("%s.%d.tmp"):format(path, vim.uv.os_getpid())
  local file = assert(io.open(temporary, "w"))
  file:write(vim.json.encode(usage.trimmed(usage.merged(M.read(path), fresh), today, days)))
  file:close()
  assert(vim.uv.fs_rename(temporary, path))
end

return M

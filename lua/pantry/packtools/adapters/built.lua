local M = {}

M.path = function()
  return vim.fn.stdpath("state") .. "/packtools/builds.json"
end

M.read = function()
  local ok, text = pcall(vim.fn.readfile, M.path())
  local okj, revs = pcall(vim.json.decode, ok and table.concat(text, "\n") or "")
  return okj and type(revs) == "table" and revs or {}
end

M.succeeded = function(name, path)
  local rev = require("pantry.packtools.adapters.heads")({ path })[path]
  if not rev then
    return
  end
  local revs = M.read()
  revs[name] = rev
  vim.fn.mkdir(vim.fs.dirname(M.path()), "p")
  vim.fn.writefile({ vim.json.encode(revs) }, M.path())
end

return M

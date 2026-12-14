local json_file = require("pantry.packtools.adapters.json_file")

local M = {}

M.path = function()
  return vim.fn.stdpath("state") .. "/packtools/builds.json"
end

M.read = function()
  return json_file(M.path())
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

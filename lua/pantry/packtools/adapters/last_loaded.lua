local json_file = require("pantry.packtools.adapters.json_file")

local path = function()
  return vim.fn.stdpath("state") .. "/packtools/last_loaded.json"
end

local M = {}

M.read = function()
  return json_file(path())
end

M.remember = function(records, now)
  if #records == 0 then
    return
  end
  local last = M.read()
  for _, record in ipairs(records) do
    last[record.plugin] = now
  end
  local file = path()
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  vim.fn.writefile({ vim.json.encode(last) }, file .. ".part")
  assert(vim.uv.fs_rename(file .. ".part", file))
end

return M

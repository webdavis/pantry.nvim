local json_file = require("pantry.packtools.adapters.json_file")

local path = function()
  return vim.fn.stdpath("state") .. "/packtools/locals.json"
end

return {
  read = function()
    return json_file(path())
  end,
  write = function(chosen)
    local file = path()
    vim.fn.mkdir(vim.fs.dirname(file), "p")
    vim.fn.writefile({ vim.json.encode(chosen) }, file .. ".part")
    assert(vim.uv.fs_rename(file .. ".part", file))
  end,
}

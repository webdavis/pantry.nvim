local json_file = require("pantry.packtools.adapters.json_file")

return function(name)
  local path = function()
    return vim.fn.stdpath("state") .. "/packtools/" .. name .. ".json"
  end
  return {
    read = function()
      return json_file(path())
    end,
    write = function(value)
      local file = path()
      vim.fn.mkdir(vim.fs.dirname(file), "p")
      local part = file .. ".part"
      vim.fn.writefile({ vim.json.encode(value) }, part)
      assert(vim.uv.fs_rename(part, file))
    end,
  }
end

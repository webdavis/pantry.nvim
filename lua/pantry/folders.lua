local M = {}

M.is_under = function(path, folder)
  return path == folder or vim.startswith(path, folder:gsub("/+$", "") .. "/")
end

M.holds = function(folders, path)
  for _, folder in ipairs(folders) do
    if M.is_under(path, folder) then
      return true
    end
  end
  return false
end

-- Returns the real paths of the folders that exist, and the folders that do not.
M.resolve = function(path, folders, fs, uv)
  vim.validate(path, folders, vim.islist, "a list of folders")
  local resolved, missing = {}, {}
  for index, folder in ipairs(folders) do
    local entry = ("%s[%d]"):format(path, index)
    vim.validate(entry, folder, "string")
    local expanded = fs.normalize(folder, { expand_env = false })
    vim.validate(entry, folder, function(value)
      local home = value == "~" or vim.startswith(value, "~/")
      return value ~= "" and (home or not vim.startswith(value, "~")) and vim.fn.isabsolutepath(expanded) == 1
    end, "an absolute folder path or a path starting with ~/")
    local real, _, code = uv.fs_realpath(expanded)
    real = real and fs.normalize(real, { expand_env = false })
    if code == "ENOENT" then
      missing[#missing + 1] = folder
    else
      vim.validate(entry, folder, function()
        local stat = real and uv.fs_stat(real)
        return stat and stat.type == "directory"
      end, "a directory")
      resolved[#resolved + 1] = real
    end
  end
  return resolved, missing
end

return M

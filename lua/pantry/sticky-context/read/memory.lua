local M = {}

M.new = function(path, fs)
  local memory = {}

  memory.load = function()
    local file = fs.open(path, "r")
    if not file then
      return {}
    end
    local decoded, heights = pcall(vim.json.decode, file:read("*a"))
    file:close()
    return decoded and type(heights) == "table" and heights or {}
  end

  memory.save = function(heights)
    local encoded, data = pcall(vim.json.encode, heights)
    if not encoded then
      return nil, data
    end
    local made, err = pcall(fs.mkdir, vim.fs.dirname(path))
    if not made then
      return nil, err
    end
    local file, temporary = fs.mkstemp(path .. ".XXXXXX")
    if not file then
      return nil, temporary
    end
    local written, write_err = fs.write(file, data, 0)
    local closed, close_err = fs.close(file)
    if written == #data and closed then
      local replaced, rename_err = fs.rename(temporary, path)
      if replaced then
        return true
      end
      err = rename_err
    else
      err = write_err or close_err or "short write"
    end
    fs.unlink(temporary)
    return nil, err
  end

  return memory
end

return M

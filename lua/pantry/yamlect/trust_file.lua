local M = {}

local owner_directory_mode = tonumber("700", 8)

local function read_open_file(uv, fd)
  local stat, problem = uv.fs_fstat(fd)
  if not stat then
    return nil, problem
  end
  if stat.type ~= "file" then
    return nil, "trust store is not a regular file"
  end
  if stat.size == 0 then
    return ""
  end
  local text, read_problem = uv.fs_read(fd, stat.size, 0)
  if not text then
    return nil, read_problem
  end
  if #text ~= stat.size then
    return nil, "short read from trust file"
  end
  return text
end

local function write_and_sync(uv, fd, text)
  local written, problem = uv.fs_write(fd, text, 0)
  if written ~= #text then
    return nil, problem or "short write to trust file"
  end
  return uv.fs_fsync(fd)
end

M.new = function(path, uv)
  uv = uv or vim.uv
  local parent = vim.fs.dirname(path)

  return {
    read = function()
      local fd, problem, code = uv.fs_open(path, uv.constants.O_NONBLOCK or "r", 0)
      if not fd then
        if code == "ENOENT" then
          return ""
        end
        return nil, problem
      end
      local text, read_problem = read_open_file(uv, fd)
      local closed, close_problem = uv.fs_close(fd)
      if not text or not closed then
        return nil, read_problem or close_problem
      end
      return text
    end,
    write = function(text)
      local made, problem = pcall(vim.fn.mkdir, parent, "p", owner_directory_mode)
      if not made then
        return nil, problem
      end

      local fd, temporary = uv.fs_mkstemp(path .. ".XXXXXX")
      if not fd then
        return nil, temporary
      end

      local synced, write_problem = write_and_sync(uv, fd, text)
      local closed, close_problem = uv.fs_close(fd)
      if synced and closed then
        local replaced, rename_problem = uv.fs_rename(temporary, path)
        if replaced then
          return true
        end
        problem = rename_problem
      else
        problem = write_problem or close_problem
      end

      uv.fs_unlink(temporary)
      return nil, problem
    end,
  }
end

return M

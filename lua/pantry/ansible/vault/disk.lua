local M = {}

local NEW_FILE_MODE = tonumber("666", 8)
local ACCESS = tonumber("777", 8)
local PERMISSIONS = tonumber("7777", 8)

M.encrypted = function(path)
  local file = io.open(path, "rb")
  local head = file and file:read(15)
  if file then
    file:close()
  end
  return head == "$ANSIBLE_VAULT;"
end

M.replace = function(path, data)
  local real = vim.fn.resolve(path)
  local stat = vim.uv.fs_stat(real)
  if stat and stat.nlink > 1 then
    return nil, "it has other hard links, which would keep its old text"
  end
  local temp =
    vim.fs.joinpath(vim.fs.dirname(real), ("." .. vim.fs.basename(real) .. ".pantry-%d"):format(vim.uv.os_getpid()))
  local fd, problem = vim.uv.fs_open(temp, "wx", stat and bit.band(stat.mode, ACCESS) or NEW_FILE_MODE)
  if not fd then
    return nil, problem
  end
  local done, failed = vim.uv.fs_write(fd, data)
  if done then
    done, failed = vim.uv.fs_fsync(fd)
  end
  vim.uv.fs_close(fd)
  if done and stat then
    done, failed = vim.uv.fs_chmod(temp, bit.band(stat.mode, PERMISSIONS))
  end
  if done then
    done, failed = vim.uv.fs_rename(temp, real)
  end
  if not done then
    vim.uv.fs_unlink(temp)
    return nil, failed
  end
  return true
end

return M

local M = { limit = 1024 * 1024, too_large = "project rules exceed 1 MiB" }

M.new = function(uv)
  local function read_open_file(fd)
    local stat, problem = uv.fs_fstat(fd)
    if not stat then
      return nil, problem
    end
    if stat.type ~= "file" then
      return nil, "project rules are not a regular file"
    end
    if stat.size > M.limit then
      return nil, M.too_large
    end
    local text, read_problem = uv.fs_read(fd, stat.size + 1, 0)
    if not text then
      return nil, read_problem
    end
    if #text == stat.size then
      return text
    end
    return nil, "project rules changed while being read"
  end

  return function(path)
    local fd, problem = uv.fs_open(path, uv.constants.O_NONBLOCK or "r", 0)
    if not fd then
      return nil, problem
    end
    local text, read_problem = read_open_file(fd)
    local closed, close_problem = uv.fs_close(fd)
    if not closed then
      return nil, close_problem
    end
    return text, read_problem
  end
end

return M

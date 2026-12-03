local M = {}

M.new = function(paths)
  local callbacks = {}
  return {
    write = function(path)
      paths[path] = "file"
      local callback = callbacks[vim.fs.dirname(path)]
      if callback then
        callback(nil, vim.fs.basename(path))
      end
    end,
    uv = {
      fs_stat = function(path, done)
        local kind = paths[path]
        done(nil, kind and { type = kind, mtime = { sec = 1, nsec = 0 } })
      end,
      fs_scandir = function(_, done)
        done()
      end,
      new_fs_event = function()
        local folder
        return {
          start = function(_, dir, _, callback)
            folder = dir
            callbacks[dir] = callback
            return true
          end,
          close = function()
            callbacks[folder] = nil
          end,
        }
      end,
    },
  }
end

return M

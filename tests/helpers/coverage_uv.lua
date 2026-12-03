local M = {}

M.new = function(paths)
  local callbacks, mtimes = {}, {}
  local hold_path, held_stat
  local notify = function(path, events)
    local callback = callbacks[vim.fs.dirname(path)]
    if callback then
      callback(nil, vim.fs.basename(path), events)
    end
  end
  return {
    watching = function()
      return next(callbacks) ~= nil
    end,
    write = function(path)
      paths[path] = "file"
      notify(path, { change = true })
    end,
    replace_without_event = function(path)
      paths[path] = "file"
      mtimes[path] = (mtimes[path] or 1) + 1
    end,
    hold_next_stat = function(path)
      hold_path = path
    end,
    finish_stat = function()
      local finish = held_stat
      held_stat = nil
      finish()
    end,
    mkdir = function(path)
      paths[path] = "directory"
      notify(path, { rename = true })
    end,
    move_away = function(path)
      local callback = callbacks[path]
      callbacks[path] = nil
      for child in pairs(paths) do
        if child == path or child:sub(1, #path + 1) == path .. "/" then
          paths[child] = nil
        end
      end
      if callback then
        callback(nil, vim.fs.basename(path), { rename = true })
      end
    end,
    uv = {
      fs_stat = function(path, done)
        local kind = paths[path]
        local stamp = { sec = mtimes[path] or 1, nsec = 0 }
        local stat = kind and { type = kind, dev = 1, ino = 1, size = 1, mtime = stamp, ctime = stamp }
        if path == hold_path then
          hold_path = nil
          held_stat = function()
            done(nil, stat)
          end
        else
          done(nil, stat)
        end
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

return function(names)
  local pending, opened, handles, watchers = {}, {}, {}, {}
  local inodes, sizes = {}, {}
  local hold_path, held_stat
  local function file_stat(path)
    local time = { sec = 1, nsec = 0 }
    return { type = "file", dev = 1, ino = inodes[path] or 1, size = sizes[path] or 2, mtime = time, ctime = time }
  end
  local fs = {
    fs_scandir = function(_, done)
      done(nil, { index = 0 })
    end,
    fs_scandir_next = function(scan)
      scan.index = scan.index + 1
      return names[scan.index], "file"
    end,
    fs_open = function(file, _, _, done)
      local fd = #opened + 1
      opened[fd], handles[fd] = file, true
      done(nil, fd)
    end,
    fs_fstat = function(fd, done)
      done(nil, file_stat(opened[fd]))
    end,
    fs_stat = function(path, done)
      local stat = file_stat(path)
      if path == hold_path then
        hold_path = nil
        held_stat = function()
          done(nil, stat)
        end
      else
        done(nil, stat)
      end
    end,
    fs_read = function(_, _, _, done)
      pending[#pending + 1] = done
    end,
    fs_close = function(fd, done)
      handles[fd] = nil
      done()
    end,
    new_fs_event = function()
      local dir
      return {
        start = function(_, path, _, changed)
          dir = path
          watchers[dir] = changed
          return true
        end,
        close = function()
          watchers[dir] = nil
        end,
      }
    end,
  }
  return {
    fs = fs,
    opened = opened,
    handles = handles,
    watchers = watchers,
    replace_without_event = function(path)
      inodes[path] = (inodes[path] or 1) + 1
    end,
    hold_next_stat = function(path)
      hold_path = path
    end,
    finish_stat = function()
      local finish = held_stat
      held_stat = nil
      finish()
    end,
    set_size = function(path, size)
      sizes[path] = size
    end,
    finish_read = function(text)
      local done = table.remove(pending, 1)
      if done then
        done(nil, text or "{}")
      end
    end,
  }
end

return function(names)
  local pending, opened, handles, watchers = {}, {}, {}, {}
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
    fs_fstat = function(_, done)
      done(nil, { type = "file", size = 2, mtime = { sec = 1, nsec = 0 } })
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
    finish_read = function(text)
      table.remove(pending, 1)(nil, text or "{}")
    end,
  }
end

local Helpers = require("tests.helpers")
local n = Helpers.n

return function()
  local r = Helpers.saving("autoreload")
  r.notices_after_collecting = function()
    return n.exec_lua([[
      vim.wait(200)
      return _G.notices
    ]])
  end
  r.notice = function()
    return n.exec_lua([[
      vim.wait(1000, function()
        return #_G.notices > 0
      end)
      return _G.notices
    ]])
  end
  r.without_neovim_watching = function()
    -- Neovim's own file watcher reloads a changed file on a real timer, so a slow test races it.
    n.exec_lua([[pcall(vim.api.nvim_del_augroup_by_name, "nvim.autoread")]])
  end
  r.fake_loop = function()
    r.without_neovim_watching()
    n.exec_lua([[
      local watches, queue = {}, {}
      local each_started = function(act)
        for _, watch in ipairs(watches) do
          if watch.on_change then
            act(watch)
          end
        end
      end
      _G.loop = {
        new_watcher = function()
          local watch = { live = false, closed = false }
          watch.start = function(self, path, _, on_change)
            local stat, err = vim.uv.fs_stat(path)
            if not stat then
              return nil, err
            end
            self.path, self.inode, self.on_change = path, stat.ino, on_change
            return 0
          end
          watch.stop = function(self)
            self.on_change, self.live = nil, false
          end
          watch.close = function(self)
            self.closed = true
          end
          watch.is_closing = function(self)
            return self.closed
          end
          table.insert(watches, watch)
          return watch
        end,
        schedule = function(callback)
          table.insert(queue, callback)
        end,
        native = function()
          return false
        end,
        go_live = function()
          each_started(function(watch)
            watch.live = true
          end)
        end,
        report_change = function(path)
          each_started(function(watch)
            if not watch.live or (watch.path ~= path and watch.path ~= vim.fs.dirname(path)) then
              return
            end
            watch.on_change()
            -- A real watch follows the file it started on, so it goes quiet once another file has that name.
            local stat = vim.uv.fs_stat(watch.path)
            if not stat or stat.ino ~= watch.inode then
              watch:stop()
            end
          end)
        end,
        settle = function()
          while #queue > 0 do
            table.remove(queue, 1)()
          end
        end,
        open_watches = function()
          return #vim.tbl_filter(function(watch)
            return not watch.closed
          end, watches)
        end,
      }
    ]])
  end
  r.neovim_watches_files = function()
    n.exec_lua("_G.loop.native = function() return true end")
  end
  r.follow = function()
    n.exec_lua([[
      local loop = _G.loop
      local disk = require("pantry.disk")
      _G.following = _G.following
        or require("pantry.autoreload.watcher").new(disk, {
          new_watcher = loop.new_watcher,
          schedule = loop.schedule,
          native = loop.native,
          autoread = require("pantry.autoreload.native").autoread,
          path = require("pantry.autoreload.buffers").file_path,
          loaded = vim.api.nvim_buf_is_loaded,
          modified = function(buf)
            return vim.bo[buf].modified
          end,
          edit = function(buf)
            vim.api.nvim_buf_call(buf, vim.cmd.edit)
          end,
          checktime = vim.cmd.checktime,
        })
      _G.following.watch(vim.api.nvim_get_current_buf())
    ]])
    r.go_live()
  end
  r.go_live = function()
    n.exec_lua("_G.loop.go_live()")
  end
  r.report_change = function(path)
    n.exec_lua("_G.loop.report_change(...)", path)
  end
  r.settle = function()
    n.exec_lua("_G.loop.settle()")
  end
  r.changed_outside = function(path)
    r.report_change(path)
    r.settle()
  end
  r.buffer = function()
    return n.api.nvim_buf_get_lines(0, 0, -1, false)
  end
  return r
end

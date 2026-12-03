local Freshness = require("pantry.sticky-context.read.report_freshness")

local M = {}
local MAX_BYTES = 4 * 1024 * 1024

local function modified(stat)
  return stat and stat.mtime.sec * 1000 + math.floor(stat.mtime.nsec / 1000000) or nil
end

M.new = function(deps)
  local fs = deps.fs

  local function reader(name)
    return deps.readers[name:match("%.(%w+)$")]
  end

  local function read(file, running, done)
    local function unreadable()
      if running() then
        fs.fs_stat(file, function(_, stat)
          done(nil, stat)
        end)
      end
    end
    fs.fs_open(file, "r", 0, function(err, fd)
      if err then
        return unreadable()
      end
      local function finish(text, stat)
        fs.fs_close(fd, function()
          if running() then
            if stat then
              done(text, stat)
            else
              unreadable()
            end
          end
        end)
      end
      if not running() then
        return finish()
      end
      fs.fs_fstat(fd, function(stat_error, stat)
        if not running() or stat_error or stat.type ~= "file" or stat.size == 0 or stat.size > MAX_BYTES then
          return finish(nil, stat)
        end
        fs.fs_read(fd, stat.size, 0, function(read_error, text)
          finish(not read_error and text or nil, stat)
        end)
      end)
    end)
  end

  return {
    check = Freshness.new({ stat = fs.fs_stat, schedule = deps.schedule }),
    accepts = function(name)
      return not name or reader(name) ~= nil
    end,
    stat = function(file, done)
      fs.fs_stat(file, function(_, stat)
        deps.schedule(function()
          done(modified(stat))
        end)
      end)
    end,
    watch = function(dir, changed)
      local watcher = fs.new_fs_event()
      if not watcher then
        return nil
      end
      local started = watcher:start(dir, {}, function(err, name)
        if not err then
          deps.schedule(function()
            changed(name)
          end)
        end
      end)
      if not started then
        watcher:close()
        return nil
      end
      return function()
        watcher:close()
      end
    end,
    scan = function(dir, done)
      local stopped = false
      local function running()
        return not stopped
      end
      fs.fs_scandir(dir, function(_, scan)
        local records, stamps = {}, {}
        local function next_file()
          if stopped then
            return
          end
          while scan do
            local name, kind = fs.fs_scandir_next(scan)
            if not name then
              break
            end
            local parse = kind == "file" and reader(name)
            if parse then
              local path = dir .. "/" .. name
              read(path, running, function(text, stat)
                deps.schedule(function()
                  if stopped then
                    return
                  end
                  stamps[path] = Freshness.stamp(stat)
                  if text then
                    for _, record in ipairs(parse(text, modified(stat))) do
                      records[#records + 1] = record
                    end
                  end
                  next_file()
                end)
              end)
              return
            end
          end
          done(records, stamps)
        end
        deps.schedule(next_file)
      end)
      return function()
        stopped = true
      end
    end,
  }
end

return M

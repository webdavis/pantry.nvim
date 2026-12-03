local Freshness = require("pantry.sticky-context.read.report_freshness")

local M = {}

local REPORTS = {
  { ".pwe/lcov.info", "lcov" },
  { "coverage/lcov.info", "lcov" },
  { "lcov.info", "lcov" },
  { "coverage.lcov", "lcov" },
  { "cover/lcov.info", "lcov" },
  { "target/lcov.info", "lcov" },
  { "target/llvm-cov/lcov.info", "lcov" },
  { "cover.out", "go" },
  { "coverage.out", "go" },
  { "llvm-cov.json", "llvm" },
  { "coverage/llvm-cov.json", "llvm" },
  { "target/llvm-cov.json", "llvm" },
  { "coverage/.resultset.json", "simplecov" },
}

local stamp_of = function(stat)
  return stat.mtime.sec + stat.mtime.nsec / 1e9
end

M.new = function(deps)
  local uv, fs = deps.uv, deps.fs
  local watching = {}
  local stamps = {}
  local freshness
  local check = Freshness.new({
    stat = uv.fs_stat,
    schedule = function(callback)
      deps.schedule(callback)()
    end,
  })
  local cancel, closed

  local changed = function()
    stamps = {}
    freshness.clear()
    if cancel then
      cancel()
    end
    cancel = deps.defer(deps.changed, 20)
  end
  freshness = Freshness.track(check, changed)

  local watch
  watch = function(dir, name)
    local entry = watching[dir]
    if not entry then
      local handle = uv.new_fs_event()
      if not handle then
        return
      end
      entry = { handle = handle, names = {} }
      local basename = fs.basename(dir)
      local ok = handle:start(dir, {}, function(err, filename, events)
        if closed or watching[dir] ~= entry then
          return
        end
        if err or events and events.rename and (not filename or filename == basename) then
          watching[dir] = nil
          handle:close()
          watch(fs.dirname(dir), basename)
          changed()
        elseif not filename or entry.names[filename] or entry.names["*.json"] and filename:match("%.json$") then
          changed()
        end
      end)
      if not ok then
        handle:close()
        return
      end
      watching[dir] = entry
    end
    entry.names[name] = true
  end

  local read = function(path, done)
    done = deps.schedule(done)
    uv.fs_open(path, "r", 0, function(_, fd)
      if not fd then
        done()
        return
      end
      uv.fs_fstat(fd, function(_, stat)
        if not stat or stat.type ~= "file" or stat.size == 0 then
          uv.fs_close(fd)
          done()
          return
        end
        uv.fs_read(fd, stat.size, 0, function(_, text)
          uv.fs_close(fd)
          if text and #text == stat.size then
            done(text, stamp_of(stat), Freshness.stamp(stat))
          else
            done()
          end
        end)
      end)
    end)
  end

  local find = function(file, done)
    local parent = file
    local observed = stamps
    local dirs, candidates = {}, {}
    local scan = function()
      if closed then
        return
      end
      local pending = 1
      local complete = function()
        pending = pending - 1
        if pending == 0 and not closed then
          deps.schedule(done)(candidates)
        end
      end
      local observe
      observe = function(base, path)
        if closed then
          complete()
          return
        end
        local folder = fs.dirname(path)
        if folder == base then
          watch(folder, fs.basename(path))
          complete()
          return
        end
        uv.fs_stat(folder, function(_, stat)
          if closed then
            complete()
          elseif stat and stat.type == "directory" then
            watch(folder, fs.basename(path))
            complete()
          else
            observe(base, folder)
          end
        end)
      end
      local probe = function(base, path, kind)
        pending = pending + 1
        uv.fs_stat(path, function(_, stat)
          if not closed and stat and stat.type == "file" then
            local revision = Freshness.stamp(stat)
            observed[path] = observed[path] or revision
            watch(fs.dirname(path), fs.basename(path))
            local found = { path = path, base = base, kind = kind, revision = revision }
            candidates[#candidates + 1] = found
          else
            observe(base, path)
            return
          end
          complete()
        end)
      end
      for _, dir in ipairs(dirs) do
        for _, report in ipairs(REPORTS) do
          probe(dir, fs.joinpath(dir, report[1]), report[2])
        end
        for _, build in ipairs({ "debug", "release" }) do
          local folder = fs.joinpath(dir, ".build", build, "codecov")
          pending = pending + 1
          uv.fs_scandir(folder, function(_, iterator)
            if not closed and iterator then
              watch(folder, "*.json")
              local name = uv.fs_scandir_next(iterator)
              while name do
                if name:match("%.json$") then
                  probe(dir, fs.joinpath(folder, name), "llvm")
                end
                name = uv.fs_scandir_next(iterator)
              end
            else
              observe(dir, fs.joinpath(folder, "*.json"))
              return
            end
            complete()
          end)
        end
      end
      complete()
    end
    local climb
    climb = function()
      local dir = fs.dirname(parent)
      if closed or not dir or dir == parent or dir == fs.dirname(dir) then
        scan()
        return
      end
      parent = dir
      dirs[#dirs + 1] = dir
      uv.fs_stat(fs.joinpath(dir, ".git"), function(_, stat)
        if stat then
          scan()
        elseif not closed then
          climb()
        end
      end)
    end
    climb()
  end

  return {
    find = find,
    read = read,
    check = function()
      freshness.check(stamps)
    end,
    close = function()
      closed = true
      freshness.clear()
      if cancel then
        cancel()
      end
      for _, entry in pairs(watching) do
        entry.handle:close()
      end
    end,
  }
end

return M

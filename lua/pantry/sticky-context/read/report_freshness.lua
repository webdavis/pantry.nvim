local M = {}

M.stamp = function(stat)
  if stat and stat.type == "file" then
    return table.concat({
      stat.dev,
      stat.ino,
      stat.size,
      stat.mtime.sec,
      stat.mtime.nsec,
      stat.ctime.sec,
      stat.ctime.nsec,
    }, ":")
  end
  return false
end

M.new = function(deps)
  return function(known, done)
    local pending, changed = 1, false
    local function complete()
      pending = pending - 1
      if pending == 0 then
        deps.schedule(function()
          done(changed)
        end)
      end
    end
    for path, stamp in pairs(known) do
      pending = pending + 1
      deps.stat(path, function(_, stat)
        changed = changed or stamp ~= M.stamp(stat)
        complete()
      end)
    end
    complete()
  end
end

M.track = function(compare, changed)
  local checking, queued
  local function check(stamps)
    if not stamps or not next(stamps) then
      return
    end
    if checking then
      queued = stamps
      return
    end
    checking = stamps
    compare(stamps, function(different)
      if checking ~= stamps then
        return
      end
      local next_check = queued
      checking, queued = nil, nil
      if different then
        changed()
      elseif next_check then
        check(next_check)
      end
    end)
  end
  return {
    check = check,
    clear = function()
      checking, queued = nil, nil
    end,
  }
end

return M

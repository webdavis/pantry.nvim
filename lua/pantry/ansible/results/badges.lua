local badge = require("pantry.ansible.results.present.badge")
local results = require("pantry.ansible.results.core.results")

local M = {}

M.new = function(deps)
  local badges = {}
  local paths, ticks, check = {}, {}, false

  local lines_of = function(buf)
    local path = deps.path(buf)
    local lines = paths[path]
    if not lines then
      return nil
    end
    local tick = deps.tick(buf)
    if ticks[buf] == nil and not deps.modified(buf) then
      ticks[buf] = tick
    end
    if ticks[buf] ~= tick then
      paths[path], ticks[buf] = nil, nil
      return nil
    end
    return lines
  end

  badges.clear = function()
    if next(paths) then
      paths, ticks = {}, {}
      deps.marks.redraw()
    end
  end

  badges.publish = function(run)
    paths, ticks, check = {}, {}, run.mode == "check"
    for path, lines in pairs(results.collect(run)) do
      local real = deps.resolve(path)
      local same = run.snapshot and deps.stamp(real) == run.snapshot[path]
      if same or (not run.snapshot and deps.mtime(real) <= run.started) then
        paths[real] = lines
      end
    end
    for _, buf in ipairs(deps.buffers()) do
      if paths[deps.path(buf)] then
        ticks[buf] = deps.modified(buf) and false or deps.tick(buf)
      end
    end
    deps.marks.redraw()
  end

  badges.entry = function(buf, line)
    local lines = lines_of(buf)
    return lines and lines[line]
  end

  badges.start = function()
    deps.marks.start({
      has = function(buf)
        return lines_of(buf) ~= nil
      end,
      badge = function(buf, line, room)
        local entry = paths[deps.path(buf)][line]
        if entry then
          return badge.fit(entry, check, room()), entry.counts.failed or entry.counts.unreachable
        end
      end,
    })
  end

  badges.stop = function()
    deps.marks.stop()
    paths, ticks = {}, {}
  end

  return badges
end

return M

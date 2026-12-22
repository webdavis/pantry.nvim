local badge = require("pantry.ansible.results.present.badge")
local results = require("pantry.ansible.results.core.results")

local M = {}

M.new = function(deps)
  local badges = {}
  local paths, seen, check = {}, {}, false

  -- A buffer shows the badges while its text is the text that ran, whatever touched it since it loaded.
  local lines_of = function(buf)
    local found = paths[deps.path(buf)]
    if not found then
      return nil
    end
    local tick = deps.tick(buf)
    if not seen[buf] or seen[buf].tick ~= tick then
      seen[buf] = { tick = tick, same = deps.digest(buf) == found.digest }
    end
    return seen[buf].same and found.lines or nil
  end

  badges.clear = function()
    if next(paths) then
      paths, seen = {}, {}
      deps.marks.redraw()
    end
  end

  badges.publish = function(run)
    paths, seen, check = {}, {}, run.mode == "check"
    for path, lines in pairs(results.collect(run)) do
      local real = deps.resolve(path)
      local same = run.snapshot and deps.stamp(real) == run.snapshot[path]
      if same or (not run.snapshot and deps.mtime(real) <= run.started) then
        paths[real] = { lines = lines, digest = deps.file_digest(real) }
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
        local entry = paths[deps.path(buf)].lines[line]
        if entry then
          return badge.fit(entry, check, room), entry.counts.failed or entry.counts.unreachable
        end
      end,
    })
  end

  badges.stop = function()
    deps.marks.stop()
    paths, seen = {}, {}
  end

  return badges
end

return M

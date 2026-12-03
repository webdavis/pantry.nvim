local Freshness = require("pantry.sticky-context.read.report_freshness")
local result = require("pantry.sticky-context.core.test_result")

local M = {}

local function stop_scan(project)
  project.waiting = nil
  if project.stop_scan then
    project.stop_scan()
    project.stop_scan = nil
  end
end

M.new = function(deps)
  local files = deps.files
  local projects = {}
  local idle

  local function invalidate(project)
    project.records, project.stamps = nil, nil
    project.freshness.clear()
    stop_scan(project)
    idle.clear()
    deps.changed()
  end

  local function project_at(root)
    if projects[root] then
      return projects[root]
    end
    local project = { dir = root .. "/.pwe" }
    projects[root] = project
    local function refresh()
      invalidate(project)
    end
    project.freshness = Freshness.track(files.check, refresh)
    local function watch_reports()
      return files.watch(project.dir, function(name)
        if projects[root] == project and files.accepts(name) then
          refresh()
        end
      end)
    end
    project.close_root = files.watch(root, function(name)
      if projects[root] == project and (name == ".pwe" or not name) then
        if project.close_reports then
          project.close_reports()
        end
        project.close_reports = watch_reports()
        refresh()
      end
    end)
    project.close_reports = watch_reports()
    return project
  end

  local function records_in(project, ready)
    if project.records then
      return ready(project.records)
    end
    if project.waiting then
      project.waiting[#project.waiting + 1] = ready
      return
    end
    local waiting = { ready }
    project.waiting = waiting
    local stop = files.scan(project.dir, function(records, stamps)
      if project.waiting == waiting then
        project.records, project.waiting = records, nil
        project.stamps = stamps
        project.stop_scan = nil
        for _, done in ipairs(waiting) do
          done(records)
        end
      end
    end)
    if project.waiting == waiting then
      project.stop_scan = stop
    end
  end

  idle = deps.idle({
    defer = deps.defer,
    changed = deps.changed,
    read = function(block, done)
      local root = deps.project(block.file)
      block.relative = deps.relative(root, block.file)
      if not block.relative then
        return done()
      end
      local cancel
      local left = false
      records_in(project_at(root), function(records)
        if left then
          return
        end
        local function finish()
          local found = result.latest(records, block)
          if found and found.status == "failed" then
            files.stat(block.file, function(time)
              done({ result = found, code_time = time })
            end)
          else
            done(found and { result = found } or nil)
          end
        end
        if block.language == "rust" then
          for _, record in ipairs(records) do
            if not record.file and record.class then
              cancel = deps.nextest(block.file, function(target)
                if not left then
                  block.rust_target = target
                  finish()
                end
              end)
              return
            end
          end
        end
        finish()
      end)
      return function()
        left = true
        if cancel then
          cancel()
        end
      end
    end,
  })

  return {
    get = function(win, block, revision, motion)
      if not block then
        idle.forget(win)
        return nil
      end
      local key = table.concat({ block.file, block.line, block.column, revision }, "\0")
      return idle.get(win, key, block, motion, block.file, revision)
    end,
    forget = idle.forget,
    check = function()
      for _, project in pairs(projects) do
        project.freshness.check(project.stamps)
      end
    end,
    clear = function()
      idle.clear()
      for _, project in pairs(projects) do
        project.freshness.clear()
        stop_scan(project)
        if project.close_reports then
          project.close_reports()
        end
        if project.close_root then
          project.close_root()
        end
      end
      projects = {}
    end,
  }
end

return M

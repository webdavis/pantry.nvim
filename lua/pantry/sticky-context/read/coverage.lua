local measure = require("pantry.sticky-context.core.coverage")
local Report = require("pantry.sticky-context.read.coverage_report")

local M = {}

local normalized = function(text)
  text = text:gsub("\r\n", "\n")
  return text:sub(-1) == "\n" and text or text .. "\n"
end

local preferred = function(a, b)
  if a.partial ~= b.partial then
    return not a.partial
  end
  return a.report.stamp > b.report.stamp
end

M.new = function(deps)
  local read_report = Report.new(deps)
  local samples = {}

  local sample = function(file, done)
    local entry = samples[file]
    if entry and entry.ready then
      done(entry.matches)
      return
    elseif entry then
      entry.waiting[#entry.waiting + 1] = done
      return
    end

    entry = { waiting = { done }, matches = {} }
    samples[file] = entry
    local finish = function()
      if samples[file] ~= entry then
        return
      end
      table.sort(entry.matches, preferred)
      entry.ready = true
      local waiting = entry.waiting
      entry.waiting = nil
      for _, callback in ipairs(waiting) do
        callback(entry.matches)
      end
    end
    deps.find(file, function(candidates)
      local left = #candidates
      if left == 0 then
        finish()
        return
      end
      for _, candidate in ipairs(candidates) do
        read_report(file, candidate, function(full, partial)
          local matches = entry.matches
          matches[#matches + 1] = full
          matches[#matches + 1] = partial
          left = left - 1
          if left ~= 0 or samples[file] ~= entry then
            return
          end
          for _, match in ipairs(matches) do
            if match.report.bases[file] == nil then
              deps.read(file, function(text, stamp)
                for _, item in ipairs(matches) do
                  local bases = item.report.bases
                  if bases[file] == nil then
                    bases[file] = text and stamp <= item.report.stamp and { text = normalized(text) } or false
                  end
                end
                finish()
              end)
              return
            end
          end
          finish()
        end)
      end
    end)
  end

  return {
    invalidate = function()
      samples = {}
    end,
    read = function(request, done)
      sample(request.file, function(matches)
        for _, match in ipairs(matches) do
          local base = match.report.bases[request.file]
          if base then
            if base.tick ~= request.tick or base.buf ~= request.buf then
              local current = deps.buffer(request)
              if not current then
                break
              end
              base.hunks = base.text == current and {} or deps.diff(base.text, current)
              base.tick, base.buf = request.tick, request.buf
            end
            if request.language == "lua" and base.unmeasured == nil then
              base.unmeasured = deps.lua_unmeasured(base.text, match.lines)
            end
            local result = measure(match.lines, request, base.hunks, base.unmeasured)
            if result and result.total > 0 then
              result.partial = match.partial
              result.retained = match.retained
              result.unit = match.kind == "go" and "statements" or nil
              done(result)
              return
            end
          end
        end
        done(nil)
      end)
    end,
  }
end

return M

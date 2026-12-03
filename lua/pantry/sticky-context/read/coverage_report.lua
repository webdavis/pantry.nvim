local go = require("pantry.sticky-context.read.coverage_go")
local lcov = require("pantry.sticky-context.read.coverage_lcov")
local llvm = require("pantry.sticky-context.read.coverage_llvm")
local simplecov = require("pantry.sticky-context.read.coverage_simplecov")
local retain = require("pantry.sticky-context.core.coverage_reports")

local M = {}

local READERS = { go = go, lcov = lcov, llvm = llvm, simplecov = simplecov }

local go_source = function(file, deps, done)
  local climb
  climb = function(path)
    local parent = deps.dirname(path)
    if not parent or parent == path then
      done()
      return
    end
    deps.read(parent .. "/go.mod", function(text)
      if text then
        local name = ("\n" .. text):match('\n%s*module%s+"?([^"%s]+)')
        done(name and name .. file:sub(#parent + 1))
      else
        climb(parent)
      end
    end)
  end
  climb(file)
end

local matches = function(file, candidate, files, normalize, import_path)
  local base = candidate.base .. "/"
  local relative = file:sub(1, #base) == base and file:sub(#base + 1) or nil
  local exact = files[file] or files[import_path] or relative and files[relative]
  if exact then
    return next(exact) and exact or nil
  end
  local tail = relative and relative:find("/", 1, true) and "/" .. relative or nil
  local found
  for source, lines in pairs(files) do
    if next(lines) then
      local absolute = source:sub(1, 1) == "/"
      local name = normalize(absolute and source or base .. source)
      if name == file then
        return lines
      end
      if absolute and tail and name:sub(-#tail) == tail then
        if found == nil then
          found = lines
        else
          found = false
        end
      end
    end
  end
  return found or nil
end

M.new = function(deps)
  local cached = {}
  return function(file, candidate, done)
    local entry = cached[candidate.path]
    if not entry then
      entry = { requested = 0, received = 0 }
      cached[candidate.path] = entry
    end
    local request = entry.requested + 1
    local loaded = function(text, stamp, revision)
      if text and request > entry.received and revision ~= entry.revision then
        entry.received = request
        local ok, files = pcall(function()
          local input = text
          if candidate.kind == "llvm" or candidate.kind == "simplecov" then
            input = deps.decode(text)
          end
          return READERS[candidate.kind](input)
        end)
        if ok and files then
          entry.held = retain(entry.held, { stamp = stamp, files = files, bases = {} })
          entry.revision = revision
        end
      end
      local held = entry.held
      if not held then
        done()
        return
      end
      local finish = function(import_path)
        local get = function(report, partial, retained)
          local lines = report and matches(file, candidate, report.files, deps.normalize, import_path)
          if lines then
            local baseline = report.bases[file] or {}
            report.bases[file] = baseline
            return {
              lines = lines,
              baseline = baseline,
              stamp = report.stamp,
              partial = partial,
              unit = candidate.kind == "go" and "statements" or nil,
              retained = retained,
            }
          end
        end
        done(get(held.full, nil, held.partial and true), get(held.partial, true))
      end
      if candidate.kind == "go" then
        go_source(file, deps, finish)
      else
        finish()
      end
    end
    if candidate.revision and candidate.revision == entry.revision then
      loaded()
    else
      entry.requested = request
      deps.read(candidate.path, loaded)
    end
  end
end

return M

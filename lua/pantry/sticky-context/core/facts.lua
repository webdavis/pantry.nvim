local history = require("pantry.sticky-context.core.history")

local M = {}

local said = function(count)
  return (count or 0) > 0
end

local problems = function(values)
  local found = values.problems
  if found and (said(found.errors) or said(found.warnings)) then
    return { name = "problems", value = found, trouble = said(found.errors) and "error" or "warn" }
  end
end

local test_failure = function(values)
  local result = values.test_result
  if result and result.status == "failed" then
    local stale = values.test_code_changed or (values.test_code_time and values.test_code_time > result.time)
    return { name = "test_result", value = stale and "stale" or "failed", trouble = stale and "warn" or "error" }
  end
end

local test_success = function(values)
  if values.test_result and values.test_result.status == "passed" then
    return { name = "test_result", value = "passed" }
  end
end

local nesting = function(values, limits)
  if values.depth and values.depth >= limits.nesting then
    return { name = "nesting", value = values.depth, trouble = "warn" }
  end
end

local complexity = function(values, limits)
  local paths = values.branches and values.branches + 1
  if paths and paths > limits.complexity then
    return { name = "complexity", value = paths, trouble = "warn" }
  end
end

local exits = function(values, limits)
  if values.returns and values.returns > limits.exits then
    return { name = "exits", value = values.returns, trouble = "warn" }
  end
end

local coverage = function(role)
  return function(values, limits)
    local found = values.coverage
    if found and found.total > 0 and found.covered < found.total then
      local trouble = found.covered * 100 < limits.coverage * found.total and "warn" or nil
      if trouble == role then
        return { name = "coverage", value = found, trouble = trouble }
      end
    end
  end
end

local arguments = function(values, limits)
  local found = values.arguments
  if found and #found > 0 then
    return { name = "arguments", value = found, trouble = #found > limits.arguments and "warn" or nil }
  end
end

local notes = function(values)
  local found = values.notes
  if found and (said(found.todo) or said(found.fixme)) then
    return { name = "notes", value = found }
  end
end

local uncommitted = function(values)
  if values.uncommitted then
    return { name = "uncommitted", value = values.uncommitted }
  end
end

local last_change = function(_, _, changed, options)
  if changed and options.history then
    return { name = "last_change", value = changed.last_change }
  end
end

local frequency = function(warn)
  return function(_, limits, changed, options)
    local shown = warn or options.history
    if shown and changed and changed.quarter > 0 and (changed.recent >= limits.commits) == warn then
      return {
        name = "commits",
        value = { quarter = changed.quarter, recent = warn and changed.recent or nil },
        trouble = warn and "warn" or nil,
      }
    end
  end
end

local doc = function(values)
  if values.doc then
    return { name = "doc", value = values.doc }
  end
end

local return_type = function(values)
  if values.return_type then
    return { name = "return_type", value = values.return_type }
  end
end

local size = function(values)
  if values.lines then
    return { name = "size", value = values.lines }
  end
end

local neighbours = function(values)
  local found = values.neighbours
  if found and (found.above or found.below) then
    return { name = "neighbours", value = found }
  end
end

local breakpoints = function(values)
  if said(values.breakpoints) then
    return { name = "breakpoints", value = values.breakpoints }
  end
end

local search_matches = function(values)
  if values.search_matches then
    return { name = "search_matches", value = values.search_matches }
  end
end

local item = function(values)
  if values.item then
    return { name = "item", value = values.item }
  end
end

local keys = function(values)
  if said(values.keys) then
    return { name = "keys", value = values.keys }
  end
end

local path = function(values)
  if values.path then
    return { name = "path", value = values.path }
  end
end

local words = function(values)
  if said(values.words) then
    return { name = "words", value = values.words }
  end
end

local tasks = function(values)
  if values.tasks and said(values.tasks.total) then
    return { name = "tasks", value = values.tasks }
  end
end

local callers = function(values)
  if values.callers and said(values.callers.count) then
    return { name = "callers", value = values.callers }
  end
end

local references = function(values)
  if said(values.references) and values.references ~= (values.callers and values.callers.count) then
    return { name = "references", value = values.references }
  end
end

local callees = function(values)
  if values.callees and #values.callees > 0 then
    return { name = "callees", value = values.callees }
  end
end

local implementations = function(values)
  if said(values.implementations) then
    return { name = "implementations", value = values.implementations }
  end
end

local family = function(values)
  if values.family then
    return { name = "family", value = values.family }
  end
end

local READERS = {
  problems,
  test_failure,
  nesting,
  complexity,
  exits,
  frequency(true),
  coverage("warn"),
  arguments,
  uncommitted,
  coverage(),
  notes,
  last_change,
  frequency(false),
  test_success,
  doc,
  return_type,
  callers,
  references,
  callees,
  implementations,
  family,
  size,
  neighbours,
  breakpoints,
  search_matches,
  item,
  keys,
  path,
  words,
  tasks,
}

M.choose = function(values, limits, now, options)
  local chosen = {}
  local changed = values.history and history.at(values.history, now) or nil
  for _, read in ipairs(READERS) do
    chosen[#chosen + 1] = read(values, limits, changed, options or {})
  end
  return chosen
end

local function_row = function(chain)
  for index = #chain, 1, -1 do
    if chain[index].kind == "function" then
      return index
    end
  end
end

M.row = function(pinned)
  return function_row(pinned) or #pinned
end

M.is_current_function = function(chain, subject)
  return chain[function_row(chain)] == subject
end

return M

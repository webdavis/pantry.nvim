local M = {}

M.next_id = function(runs)
  local highest = 0
  for _, run in ipairs(runs) do
    highest = math.max(highest, run.id)
  end
  return highest + 1
end

M.last = function(runs, root)
  local last
  for _, run in ipairs(runs) do
    if run.root == root and (not last or run.id > last.id) then
      last = run
    end
  end
  return last
end

M.find = function(runs, id)
  for _, run in ipairs(runs) do
    if run.id == id then
      return run
    end
  end
end

local active = function(run)
  return run.result == nil
end

M.current = function(runs, selected)
  local chosen, earliest
  for _, run in ipairs(runs) do
    if active(run) then
      if run.waiting then
        return run
      elseif run.id == selected then
        chosen = run
      elseif not earliest or run.id < earliest.id then
        earliest = run
      end
    end
  end
  return chosen or earliest
end

M.order = function(runs)
  local ordered = vim.list_extend({}, runs)
  table.sort(ordered, function(a, b)
    return a.id > b.id
  end)
  return ordered
end

M.past = function(runs, keep, shown)
  local past, kept = {}, 0
  for _, run in ipairs(M.order(runs)) do
    if not active(run) and run.id ~= shown then
      kept = kept + 1
      if kept > keep then
        past[#past + 1] = run
      end
    end
  end
  return past
end

local RECORDED =
  { "id", "root", "kind", "path", "name", "hosts", "mode", "started", "duration", "result", "exit", "narrowed" }

M.record = function(run)
  local record = {}
  for _, field in ipairs(RECORDED) do
    record[field] = run[field]
  end
  return record
end

local KINDS = { playbook = true, role = true }
local MODES = { run = true, check = true }

local is_record = function(record)
  return type(record) == "table"
    and type(record.id) == "number"
    and KINDS[record.kind]
    and MODES[record.mode]
    and type(record.root) == "string"
    and type(record.path) == "string"
    and type(record.name) == "string"
end

M.restore = function(records)
  return vim.tbl_map(function(record)
    return vim.tbl_extend("keep", record, { result = "lost" })
  end, vim.tbl_filter(is_record, records))
end

local key = function(run)
  return ("%s %s %s"):format(run.root, run.started, run.id)
end

M.merge = function(disk, ours, keep)
  local merged, seen = {}, {}
  for _, run in ipairs(ours) do
    seen[key(run)] = true
    merged[#merged + 1] = run
  end
  for _, run in ipairs(disk) do
    if not seen[key(run)] then
      merged[#merged + 1] = run
    end
  end
  table.sort(merged, function(a, b)
    return a.started > b.started
  end)
  local kept, finished = {}, 0
  for _, run in ipairs(merged) do
    finished = finished + (active(run) and 0 or 1)
    if active(run) or finished <= keep then
      kept[#kept + 1] = run
    end
  end
  return kept
end

return M

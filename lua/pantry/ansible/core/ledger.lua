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

return M

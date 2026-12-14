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

return M

local M = {}

M.of = function(node, text)
  local found = { words = 0, tasks = { done = 0, total = 0 } }
  for line in text:gmatch("[^\n]+") do
    for word in line:gsub("^%s*[-*+] %[[ xX]%]", ""):gmatch("%S+") do
      found.words = found.words + (word:find("%w") and 1 or 0)
    end
  end
  local function count_tasks(at)
    for child in at:iter_children() do
      local kind = child:type()
      if kind == "task_list_marker_checked" then
        found.tasks.done = found.tasks.done + 1
        found.tasks.total = found.tasks.total + 1
      elseif kind == "task_list_marker_unchecked" then
        found.tasks.total = found.tasks.total + 1
      elseif child:named() then
        count_tasks(child)
      end
    end
  end
  count_tasks(node)
  return found
end

return M

local M = {}

local PROBLEMS = {
  no_task = "ansible: no task under the cursor or in the selection.",
  nested = "ansible: that task is inside a block. Select the whole block to run it.",
  plays = "ansible: the selected tasks are in more than one play.",
  handler = "ansible: a handler runs only when a task notifies it.",
  not_tasks = "ansible: only tasks of a playbook or of a role's tasks folder run alone.",
}

M.problem = function(problem)
  return PROBLEMS[problem]
end

M.depends = function(role)
  return ("ansible: role %s has dependencies, which would run too."):format(role)
end

M.name = function(path, count)
  return ("%s · %d %s"):format(path, count, count == 1 and "task" or "tasks")
end

return M

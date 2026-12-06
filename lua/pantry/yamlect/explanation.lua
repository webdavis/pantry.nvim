local M = {}

local function location(item, source)
  source = source or item.source
  if item.lnum then
    return source .. " line " .. item.lnum
  end
  if item.index then
    return source .. " rule " .. item.index .. (item.field and "." .. item.field or "")
  end
  if item.rule then
    return source .. (type(item.rule) == "number" and " rule " or ": ") .. item.rule
  end
  return source
end

M.problem = function(problem, source)
  return location(problem, source) .. ": " .. problem.message
end

M.notice = function(path, problems)
  local lines = { "yamlect: " .. vim.fn.strtrans(path) }
  for _, problem in ipairs(problems) do
    lines[#lines + 1] = M.problem(problem, "project")
  end
  vim.schedule(function()
    vim.notify(table.concat(lines, "\n"), vim.log.levels.WARN)
  end)
end

M.project = function(project)
  local path = project.path and vim.fn.strtrans(project.path)
  return "Project rules: " .. project.state .. (path and " (" .. path .. ")" or "")
end

M.format = function(decision, schema)
  if not decision then
    return "yamlect did not name this buffer."
  end
  local lines = {
    ("yamlect: %s (%s)"):format(decision.type, decision.filetype),
    "Source: " .. location(decision),
    "Root: " .. (decision.root or "none"),
  }
  if decision.project then
    lines[#lines + 1] = M.project(decision.project)
  end
  if schema then
    lines[#lines + 1] = "Schema: " .. schema
  end
  for _, problem in ipairs(decision.problems) do
    lines[#lines + 1] = M.problem(problem)
  end
  return table.concat(lines, "\n")
end

return M

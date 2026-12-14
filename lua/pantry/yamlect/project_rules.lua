local hook = require("pantry.yamlect.hook")

local M = {}

local function project_problem(message)
  return { { source = "project", message = message } }
end

M.new = function(deps)
  local store, catalog, read = deps.store, deps.catalog, deps.read
  local loaded = {}

  local function status(project)
    if not project then
      return "absent"
    end
    if project.problem then
      return "blocked", nil, project.problem
    end
    local text, problem = read(project.path)
    if not text then
      return "blocked", nil, problem
    end
    local state, store_problem = store.status(project.path, text)
    if not state then
      return "blocked", nil, "could not read yamlect trust store: " .. store_problem
    end
    return state, text
  end

  local function get(project, filename)
    if not project then
      return nil, "absent"
    end
    local path = project.path
    local cached = loaded[path]
    if not cached then
      cached = {}
      loaded[path] = cached
    end
    local loud = hook.is_yaml(filename)
    local state, text, problem = status(project)
    if state == "blocked" then
      local problems = project_problem(problem)
      if loud and cached.blocked ~= problem then
        cached.blocked = problem
        deps.notice(path, problems)
      end
      return nil, state, problems
    end
    cached.blocked = nil
    if state ~= "trusted" then
      return nil, state
    end

    if cached.text ~= text then
      local types, resolve = catalog.project_types()
      local list, load_problem = deps.load(text, path, types)
      local compiled, problems
      if not list then
        problems = project_problem(load_problem)
      else
        compiled, problems = deps.compile(list, resolve)
        for _, skipped in ipairs(problems) do
          skipped.source = "project"
        end
      end
      cached.text, cached.compiled, cached.problems = text, compiled, problems
    end
    if loud and cached.noticed ~= text and #cached.problems > 0 then
      cached.noticed = text
      deps.notice(path, cached.problems)
    end
    return cached.compiled, state, cached.problems
  end

  local function inspect(project)
    local state, text, problem = status(project)
    if problem then
      return state, project_problem(problem)
    end
    local cached = project and loaded[project.path]
    return state, state == "trusted" and cached and cached.text == text and cached.problems or nil
  end

  return {
    status = status,
    get = get,
    inspect = inspect,
  }
end

return M

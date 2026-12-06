local M = {}

local function authorized()
  return "trusted"
end

M.new = function(deps)
  local store, catalog, read = deps.store, deps.catalog, deps.read
  local loaded, blocked = {}, {}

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

  local function resolve(value)
    return catalog:name(value)
  end

  local function get(project)
    local state, text, problem = status(project)
    if state == "blocked" then
      local problems = { { message = problem } }
      if blocked[project.path] ~= problem then
        blocked[project.path] = problem
        deps.notice(project.path, problems)
      end
      return nil, state, problems
    end
    if project then
      blocked[project.path] = nil
    end
    if state ~= "trusted" then
      return nil, state
    end

    local path = project.path
    local cached = loaded[path]
    if not cached or cached.text ~= text then
      local list, load_problem = deps.load(text, path, catalog.types, authorized)
      local compiled, problems
      if not list then
        problems = { { message = load_problem } }
      else
        compiled, problems = deps.compile(list, resolve)
      end
      cached = { text = text, compiled = compiled, problems = problems }
      loaded[path] = cached
      if #problems > 0 then
        deps.notice(path, problems)
      end
    end
    return cached.compiled, state, cached.problems
  end

  return { status = status, get = get }
end

return M

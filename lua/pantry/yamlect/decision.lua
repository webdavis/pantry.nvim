local hook = require("pantry.yamlect.hook")

local M = {}
local rule_sources = { "project", "user" }

local function collect(decision, source, problems)
  if not problems then
    return
  end
  for _, problem in ipairs(problems) do
    decision.problems[#decision.problems + 1] = {
      source = source,
      index = problem.index,
      field = problem.field,
      lnum = problem.lnum,
      message = problem.message,
    }
  end
end

local function winner(decision, catalog, name, source, rule)
  decision.type = name
  decision.filetype = catalog:filetype(name)
  decision.source = source
  decision.rule = rule
  return decision
end

M.new = function(deps)
  local catalog, read_comment = deps.catalog, deps.read_comment
  local match_rules, detect_builtin = deps.match_rules, deps.detect_builtin
  local function match_sources(decision, rule_file, sources)
    if not rule_file.root then
      return
    end
    for _, source in ipairs(rule_sources) do
      local compiled = sources[source]
      if compiled then
        local matched, index, skipped = match_rules(compiled, rule_file)
        collect(decision, source, skipped)
        if matched then
          return matched, source, index
        end
      end
    end
  end

  local function choose(file, sources)
    local rule_file = sources.rule_file or file
    local decision = { root = rule_file.root, project = sources.project_info, problems = {} }
    collect(decision, "project", sources.project_problems)
    local yaml = hook.is_yaml(file.path)
    local matched, source, index
    if not yaml then
      if not file.lines then
        return
      end
      matched, source, index = match_sources(decision, rule_file, sources)
      if not matched then
        return
      end
    end
    if file.lines then
      if sources.override then
        return winner(decision, catalog, sources.override, "override")
      end

      local name, problems = read_comment(file.header or file.lines, catalog)
      collect(decision, "comment", problems)
      if name then
        return winner(decision, catalog, name, "comment")
      end

      if yaml then
        matched, source, index = match_sources(decision, rule_file, sources)
      end
      if matched then
        return winner(decision, catalog, matched, source, index)
      end
    end

    local name, rule, version = detect_builtin(file)
    if name then
      return winner(decision, catalog, name, "builtin", rule), version
    end
    return winner(decision, catalog, "yaml", "default")
  end

  return function(file, sources)
    local decision, version = choose(file, sources)
    if decision then
      decision.schema = catalog:schema(decision.type, file, version)
    end
    return decision
  end
end

return M

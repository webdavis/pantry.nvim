local M = {}

M.missing = function(target)
  local what = target.missing
  if target.templated then
    return ("ansible: %s depends on a variable, so Ansible finds it only when the play runs"):format(
      what.ref.source or what.ref.name
    )
  elseif target.runtime then
    return ("ansible: %s is set by Ansible at run time"):format(what.name)
  elseif what.kind == "file" then
    return ("ansible: no file %s where Ansible looks"):format(what.ref.source)
  elseif what.kind == "role" then
    return ("ansible: no role %s where Ansible looks"):format(what.ref.name)
  elseif what.kind == "handler" then
    return ("ansible: no handler named %s"):format(what.name)
  end
  return ("ansible: %s is defined nowhere in the project"):format(what.name)
end

M.list_title = function(what)
  if what.kind == "handler" then
    return "ansible: handlers named " .. what.name
  elseif what.kind == "variable" then
    return "ansible: definitions of " .. what.name
  end
  return "ansible: files named on this line"
end

M.target_text = function(target)
  if target.level then
    return ("%s  %s: %s"):format(target.level, target.name, target.vault and "encrypted" or target.value)
  elseif target.listen then
    return "handler " .. (target.name or table.concat(target.listen, ", "))
  end
  return ""
end

local subject = function(what)
  if what.kind == "role" then
    return "role " .. what.ref.name
  elseif what.kind == "handler" or what.kind == "handler_def" then
    return "handler " .. what.name
  elseif what.kind == "variable" then
    return "variable " .. what.name
  end
  local path = what.path or what.ref.found or what.ref.source
  return "file " .. path:match("[^/]*$")
end

M.uses_title = function(what)
  return "ansible: uses of " .. subject(what)
end

M.no_uses = function(what)
  return ("ansible: no uses of %s in the project"):format(subject(what))
end

M.NOTHING_TO_FIND = "ansible: no role, handler, variable or template here"

M.NO_EXPRESSION = "ansible: no Jinja expression or variable here"

M.IN_VAULT = "ansible: this action reads no decrypted vault"

M.NO_YAML = "ansible: the yaml tree-sitter parser is missing, so the jar cannot read the project"

M.trust = function(roles)
  if roles then
    return "This runs the project's inventory and plugins, and loads the play's roles for the value. Continue?"
  end
  return "This runs the project's inventory and plugins. Continue?"
end

M.NO_ENVIRONMENT = "The project's environment does not exist yet. Run uv sync in the project, then ask again."

M.not_template = function(name)
  return ("ansible: %s is no Jinja template of the project"):format(name)
end

return M

local value = require("pantry.ansible.project.present.value")

local M = {}

local PREVIEW = 10

M.relative = function(root, path)
  return vim.startswith(path, root .. "/") and path:sub(#root + 2) or path
end

local fence = function(path, lines)
  local out = { "```" .. (path:match("%.ya?ml$") and "yaml" or "") }
  for index = 1, math.min(#lines, PREVIEW) do
    out[#out + 1] = lines[index]
  end
  if #lines > PREVIEW then
    out[#out + 1] = "…"
  end
  out[#out + 1] = "```"
  return out
end

M.file = function(root, ref, contents)
  if ref.templated then
    return { ("**%s** depends on a variable, so Ansible finds it only when the play runs."):format(ref.source) }
  elseif not ref.found then
    local lines = { ("**%s** is not found. Ansible looks in:"):format(ref.source) }
    for _, candidate in ipairs(ref.candidates) do
      lines[#lines + 1] = "- " .. M.relative(root, candidate)
    end
    return lines
  end
  local lines = { ("**%s**"):format(M.relative(root, ref.found)) }
  if (contents.lines[1] or ""):match("^%$ANSIBLE_VAULT") then
    lines[#lines + 1] = "Encrypted with Ansible Vault."
  elseif contents.directory then
    lines[#lines + 1] = "A folder."
  else
    vim.list_extend(lines, fence(ref.found, contents.lines))
  end
  return lines
end

M.role = function(root, ref, info)
  if not ref.found then
    return M.file(root, { source = "role " .. ref.name, candidates = ref.candidates, templated = ref.templated })
  end
  local lines = { ("**role %s**  %s"):format(ref.name, M.relative(root, info.dir)) }
  if info.description then
    lines[#lines + 1] = info.description
  end
  lines[#lines + 1] = "Task files: " .. (#info.tasks > 0 and table.concat(info.tasks, ", ") or "none")
  lines[#lines + 1] = "Defaults: " .. (#info.defaults > 0 and table.concat(info.defaults, ", ") or "none")
  return lines
end

local task_lines = function(lines, row)
  local first = lines[row + 1] or ""
  local indent = #first:match("^%s*")
  local found = { first }
  for index = row + 2, #lines do
    local line = lines[index]
    if
      line:match("^%s*%- ") and #line:match("^%s*") <= indent or (line:find("%S") and #line:match("^%s*") < indent)
    then
      break
    end
    found[#found + 1] = line
  end
  return found
end

M.handlers = function(root, name, handlers, lines_of)
  if #handlers == 0 then
    return { ("No handler named **%s**."):format(name) }
  end
  local lines = { ("**handler %s**"):format(name) }
  for _, handler in ipairs(handlers) do
    lines[#lines + 1] = ("%s:%d"):format(M.relative(root, handler.path), handler.row + 1)
    vim.list_extend(lines, fence(handler.path, task_lines(lines_of(handler.path), handler.row)))
  end
  return lines
end

local VAULT = "It comes from a vault, and the jar never decrypts a vault."

local valued = function(result, encrypted, label)
  if not result then
    return { ("Asking Ansible for the %s…"):format(label:lower()) }
  elseif not result.ok then
    local problem = value.from_vault(result.problem) and VAULT or result.problem
    if encrypted and problem:find("is undefined", 1, true) then
      problem = problem .. ". It may come from a vault file, and the jar never decrypts a vault."
    end
    return { ("No %s for %s. %s"):format(label:lower(), result.host or "a host", problem) }
  end
  local shown = value.lines(result.value)
  if #shown == 1 then
    return { ("%s for %s: `%s`"):format(label, result.host, shown[1]) }
  end
  local lines = { ("%s for %s:"):format(label, result.host), "```yaml" }
  vim.list_extend(lines, shown)
  lines[#lines + 1] = "```"
  return lines
end

M.final = function(result, encrypted)
  return valued(result, encrypted, "Final value")
end

M.evaluated = function(expression, result, encrypted)
  local lines = { ("**%s**"):format(expression) }
  vim.list_extend(lines, valued(result, encrypted, "Value"))
  return lines
end

M.variable = function(root, name, defs, result, encrypted, key, runtime)
  local lines = { ("**%s**"):format(name) }
  if result then
    vim.list_extend(lines, M.final(result, encrypted))
  else
    lines[#lines + 1] = ("`%s` shows its value for a host."):format(key)
  end
  lines[#lines + 1] = ""
  if #defs == 0 then
    lines[#lines + 1] = runtime and "Set by Ansible at run time." or "Defined nowhere in the project."
    return lines
  end
  lines[#lines + 1] = "Definitions, the one that wins first:"
  for _, def in ipairs(defs) do
    local shown = def.vault and "encrypted" or def.value
    lines[#lines + 1] = ("- %s  %s:%d  %s"):format(def.level, M.relative(root, def.path), def.row + 1, shown)
  end
  return lines
end

M.hosts = function(pattern, matches, key)
  local lines = { ("**hosts: %s**"):format(pattern) }
  if pattern:find("{{", 1, true) then
    lines[#lines + 1] = "The pattern uses Jinja, so Ansible picks its hosts only when the play runs."
  elseif not matches then
    lines[#lines + 1] = ("The inventory is a script, which K never runs. `%s` lists its hosts."):format(key)
  elseif #matches == 0 then
    lines[#lines + 1] = "No host of the inventory matches."
  else
    lines[#lines + 1] = ("Matches %d %s:"):format(#matches, #matches == 1 and "host" or "hosts")
    for _, host in ipairs(matches) do
      lines[#lines + 1] = "- " .. host
    end
  end
  return lines
end

return M

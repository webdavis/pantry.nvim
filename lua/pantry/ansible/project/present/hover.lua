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

return M

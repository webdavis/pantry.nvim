local search = require("pantry.ansible.project.core.search")
local tree = require("pantry.ansible.project.core.tree")

local M = {}

local CONTEXT_KEYS = { "vars", "vars_files" }
local WITH_ROLES = { "vars", "vars_files", "roles" }

local ROLE_LEVELS = { ["role defaults"] = true, ["role vars"] = true, ["role params"] = true }

local play_at = function(idx, path, row)
  for _, play in ipairs(tree.items(idx.trees[path])) do
    if play.kind == "map" and play.row <= row and row <= play.end_row and tree.get(play, "hosts") then
      return play
    end
  end
end

M.context = function(idx, path, row)
  local kind = idx.kinds[path]
  if kind == "playbook" then
    local play = play_at(idx, path, row)
    local hosts = play and tree.text(tree.get(play, "hosts"))
    return { dir = vim.fs.dirname(path), path = path, play = play, hosts = hosts }
  end
  local role = search.role_of(idx.project, path)
  if role then
    return { dir = vim.fs.dirname(vim.fs.dirname(role.dir)), role = role.dir }
  end
  return { dir = idx.project.root }
end

local block = function(lines, pair)
  local value = pair.value
  local last = value and value.end_row or pair.key.row
  if value and value.end_col == 0 and last > pair.key.row then
    last = last - 1
  end
  local found = { "  " .. lines[pair.key.row + 1]:sub(pair.key.col + 1) }
  for row = pair.key.row + 2, last + 1 do
    local line = lines[row] or ""
    local indent = #line:match("^%s*")
    found[#found + 1] = "  " .. line:sub(math.min(indent, pair.key.col) + 1)
  end
  return found
end

M.needs_roles = function(defs, names)
  for _, def in ipairs(defs) do
    if names[def.name] and ROLE_LEVELS[def.level] then
      return true
    end
  end
  return false
end

M.playbook = function(query, tag)
  local context, lines = query.context, query.source
  local playbook = {
    "- hosts: " .. vim.json.encode(query.host),
    "  gather_facts: false",
  }
  if context.play then
    for _, key in ipairs(query.roles and WITH_ROLES or CONTEXT_KEYS) do
      local _, pair = tree.get(context.play, key)
      if pair then
        vim.list_extend(playbook, block(lines, pair))
      end
    end
  elseif context.role and query.roles then
    vim.list_extend(playbook, { "  roles:", "    - role: " .. vim.json.encode(context.role) })
  end
  vim.list_extend(playbook, {
    "  tasks:",
    "    - name: pantry",
    "      ansible.builtin.debug:",
    "        msg: " .. vim.json.encode(query.expression),
    "      tags: [" .. tag .. "]",
  })
  return playbook
end

M.args = function(path, tag)
  return { path, "--tags", tag, "--skip-tags", "always", "--check" }
end

M.template = function(path)
  return "{{ lookup('template', " .. vim.json.encode(path) .. ") }}"
end

M.braced = function(expression)
  if expression:find("{{", 1, true) or expression:find("{%", 1, true) then
    return expression
  end
  return "{{ " .. expression .. " }}"
end

local decode = function(text)
  local ok, decoded = pcall(vim.json.decode, text, { luanil = { object = true, array = true } })
  return ok and decoded or nil
end

M.parse = function(stdout, problem)
  local status, json = (stdout or ""):match("|%s*(%u+)!?%s*=>%s*(.*%})")
  local result = json and decode(json)
  if status == "SUCCESS" and result then
    return { ok = true, value = result.msg }
  elseif result and result.msg then
    return { ok = false, problem = tostring(result.msg):match(".*'msg': (.*)$") or tostring(result.msg) }
  end
  return { ok = false, problem = problem }
end

return M

local guard = require("pantry.yamlect.guard")
local hook = require("pantry.yamlect.hook")
local plain_list = require("pantry.yamlect.rule_list")

local M = {}

local rule_keys = { glob = true, type = true, any_name = true }

local function compile_rule(rule, index, resolve)
  if type(rule) ~= "table" then
    return nil, "expected a table"
  end
  for key in next, rule do
    if not rule_keys[key] then
      return nil, "unknown rule key", type(key) == "string" and key or "<non-string key>"
    end
  end

  local pattern, glob = nil, rawget(rule, "glob")
  if glob ~= nil then
    if type(glob) ~= "string" then
      return nil, "expected a string", "glob"
    end
    if vim.startswith(glob, "/") or vim.startswith(glob, "./") then
      return nil, "expected a root-relative glob without / or ./ at the start", "glob"
    end
    local ok, result = pcall(vim.glob.to_lpeg, glob)
    if not ok then
      return nil, (result:gsub("^.-:%d+: ", "", 1)), "glob"
    end
    pattern = result
  end

  local any_name = rawget(rule, "any_name")
  if any_name ~= nil and type(any_name) ~= "boolean" then
    return nil, "expected a boolean", "any_name"
  end
  if any_name and not pattern then
    return nil, "expected a glob with any_name", "any_name"
  end

  local value = rawget(rule, "type")
  local entry = { index = index, pattern = pattern, any_name = any_name }
  if type(value) == "function" then
    entry.callback = value
    return entry
  end
  local name, message = resolve(value)
  if not name then
    return nil, message, "type"
  end
  entry.name = name
  return entry
end

M.compile = function(list, resolve, option_path)
  local entries, problems = {}, {}
  local compiled = { entries = entries, resolve = resolve }

  local function report(message, index, field)
    if option_path then
      local path = option_path .. (index and ("[%d]"):format(index) or "") .. (field and "." .. field or "")
      error(path .. ": " .. message, 0)
    end
    problems[#problems + 1] = { index = index, field = field, message = message }
  end

  local checked, problem = plain_list(list)
  if not checked then
    report(problem)
    return compiled, problems
  end

  for index, rule in ipairs(checked) do
    local entry, message, field = compile_rule(rule, index, resolve)
    if entry then
      entries[#entries + 1] = entry
    else
      report(message, index, field)
    end
  end
  return compiled, problems
end

local function match_type(rule, file, path, resolve)
  if not rule.callback then
    return rule.name
  end
  local ok, value = guard.run(rule.callback, {
    path = path,
    root = file.root,
    lines = file.lines and vim.list_slice(file.lines),
  })
  if not ok then
    return nil, value
  end
  if value ~= nil then
    return resolve(value)
  end
end

M.match = function(compiled, file)
  local path = file.path
  local yaml = hook.is_yaml(path)
  local problems
  for _, rule in ipairs(compiled.entries) do
    if (yaml or rule.any_name) and (not rule.pattern or rule.pattern:match(path)) then
      local name, message = match_type(rule, file, path, compiled.resolve)
      if name then
        return name, rule.index, problems
      end
      if message then
        problems = problems or {}
        problems[#problems + 1] = { index = rule.index, field = "type", message = message }
      end
    end
  end
  return nil, nil, problems
end

M.names_other = function(compiled)
  for _, rule in ipairs(compiled and compiled.entries or {}) do
    if rule.any_name then
      return true
    end
  end
  return false
end

return M

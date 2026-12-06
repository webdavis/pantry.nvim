local plain_list = require("pantry.yamlect.rule_list")

local M = {}

local function compile_rule(rule, index, resolve)
  if type(rule) ~= "table" then
    return nil, "expected a table"
  end
  for key in next, rule do
    if key ~= "glob" and key ~= "type" then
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

  local name, message = resolve(rawget(rule, "type"))
  if not name then
    return nil, message, "type"
  end
  return { index = index, pattern = pattern, name = name }
end

M.compile = function(list, resolve, option_path)
  local entries, problems = {}, {}
  local compiled = { entries = entries }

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

M.match = function(compiled, file)
  local path = file.path
  for _, rule in ipairs(compiled.entries) do
    if not rule.pattern or rule.pattern:match(path) then
      return rule.name, rule.index
    end
  end
end

return M

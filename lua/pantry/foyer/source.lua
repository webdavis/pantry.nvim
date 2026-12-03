local strings = require("pantry.validate").strings
local tasks = require("pantry.foyer.tasks")

local M = {}

local is_kind = function(...)
  local kinds = { ... }
  return function(value)
    return vim.tbl_contains(kinds, type(value))
  end
end

local FIELDS = {
  due = is_kind("string"),
  priority = is_kind("string", "number"),
  path = is_kind("string"),
  line = function(value)
    return type(value) == "number" and value == math.floor(value) and value >= 1
  end,
}

local one_line = function(text)
  return (text:gsub("%s*\n%s*", " "))
end

local checked = function(name, items, from)
  if type(items) ~= "table" or not vim.islist(items) then
    return { name = name, problem = from .. " gave no task list" }
  end
  for index, item in ipairs(items) do
    if type(item) ~= "table" or type(item.text) ~= "string" then
      return { name = name, problem = ("task %d from %s has no text"):format(index, from) }
    end
    for field, is_good in pairs(FIELDS) do
      if item[field] ~= nil and not is_good(item[field]) then
        return { name = name, problem = ("task %d from %s has a bad %s"):format(index, from, field) }
      end
    end
    item.text = one_line(item.text)
    item.due = item.due and one_line(item.due)
  end
  return { name = name, items = items }
end

M.answer = function(name, result, map, root)
  if result.error then
    return { name = name, problem = ("could not run %s: %s"):format(name, result.error) }
  end
  if result.code ~= 0 then
    local reason = (result.stderr or ""):match("^[^\n]+")
    return {
      name = name,
      problem = ("%s failed with exit code %d"):format(name, result.code) .. (reason and (": " .. reason) or ""),
    }
  end
  local is_json, data = pcall(vim.json.decode, result.stdout, { luanil = { object = true, array = true } })
  if not is_json and not map then
    return { name = name, problem = name .. " printed no JSON" }
  end
  data = is_json and data or result.stdout
  if not map then
    return checked(name, data, name)
  end
  local mapped, items = pcall(map, data, root)
  if not mapped then
    return { name = name, problem = "map failed: " .. tostring(items):match("^[^\n]*") }
  end
  return checked(name, items, "map")
end

local resolve = function(source, root)
  if type(source) == "function" then
    return pcall(source, root)
  end
  return true, source
end

local is_source_argv = function(source)
  return type(source) == "table"
    and #source > 0
    and vim.iter(source):all(function(word)
      return type(word) == "string"
    end)
end

M.is_argv = function(source)
  return strings(source) and #source > 0
end

M.load = function(options, root, tools, done)
  local made, source = resolve(options.source, root)
  if not made then
    return done({ name = "source", problem = "source failed: " .. tostring(source):match("^[^\n]*") })
  elseif source == nil then
    return done(nil)
  elseif type(source) == "string" then
    if options.map then
      return done({ name = source, problem = "map reads only the output of a command" })
    end
    local path = source:match("^[/~]") and vim.fs.normalize(source) or root .. "/" .. source
    local items = tasks.open(tools.read(path), math.huge)
    for _, item in ipairs(items) do
      item.path = path
    end
    return done({ name = source, items = items })
  elseif is_source_argv(source) then
    local name = vim.fs.basename(source[1])
    return tools.run(source, root, function(result)
      done(M.answer(name, result, options.map, root))
    end)
  end
  done({ name = "source", problem = "source gave no file or argv" })
end

M.open = function(item, root, tools)
  if item.path then
    tools.open(item.path:match("^[/~]") and vim.fs.normalize(item.path) or root .. "/" .. item.path, item.line)
  end
end

return M

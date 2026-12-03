local M = {}

local defaults = function()
  return {
    limit = 9,
    width = 74,
    hint = true,
    tasks = { source = "TASKS.md", count = 3, title = "Tasks" },
    untracked = true,
    ignored = false,
    pins = { r = "README.md", a = "AGENTS.md", t = "TASKS.md", j = "justfile" },
    actions = {},
    auto = true,
  }
end

local check = function(name, value, validator, message)
  vim.validate("pantry.foyer." .. name, value, validator, false, message)
end

local integer = function(least)
  return function(value)
    return type(value) == "number" and value == math.floor(value) and value >= least and value < math.huge
  end,
    ("an integer of at least %d"):format(least)
end

local function_or_off = function(value)
  return value == nil or value == false or type(value) == "function"
end

local is_letter = function(key)
  return type(key) == "string" and key:match("^%a$") ~= nil and key ~= "q"
end

local is_argv = function(value)
  return vim.islist(value)
    and #value > 0
    and vim.iter(value):all(function(word)
      return type(word) == "string"
    end)
end

local check_tasks = function(tasks)
  check("tasks", tasks, function(value)
    return value == false or type(value) == "table"
  end, "a table or false")
  if not tasks then
    return
  end
  for _, removed in ipairs({ "file", "command" }) do
    check("tasks." .. removed, tasks[removed], "nil", "nothing: use tasks.source")
  end
  check("tasks.source", tasks.source, function(value)
    return type(value) == "string" or type(value) == "function" or is_argv(value)
  end, "a file name, a list of words or a function")
  check("tasks.map", tasks.map, function_or_off, "a function")
  check("tasks.open", tasks.open, function_or_off, "a function")
  check("tasks.title", tasks.title, "string")
  check("tasks.count", tasks.count, integer(0))
end

local check_keys = function(pins, actions)
  check("pins", pins, function(value)
    return value == false or type(value) == "table"
  end, "a table or false")
  for key, name in pairs(pins or {}) do
    check("pins." .. key, name, function(value)
      return is_letter(key) and (value == false or type(value) == "string")
    end, "a file name or false, on one letter other than q")
  end
  check("actions", actions, "table")
  for key, action in pairs(actions) do
    check("actions." .. key, action, function(value)
      return is_letter(key) and type(value) == "table" and not (pins and pins[key])
    end, "a table on one letter that is not q and that no pin uses")
    check("actions." .. key .. ".label", action.label, "string")
    check("actions." .. key .. ".run", action.run, "function")
  end
end

M.resolve = function(opts)
  vim.validate("pantry.foyer", opts, "table")
  local config = vim.tbl_deep_extend("force", defaults(), opts)
  for _, name in ipairs({ "auto", "hint", "untracked", "ignored" }) do
    check(name, config[name], "boolean")
  end
  check("enabled", config.enabled, function(value)
    return value == nil or type(value) == "boolean"
  end, "a boolean")
  check("width", config.width, integer(1))
  check("limit", config.limit, integer(0))
  check("icon", config.icon, function_or_off, "a function")
  check_tasks(config.tasks)
  check_keys(config.pins, config.actions)
  return config
end

return M

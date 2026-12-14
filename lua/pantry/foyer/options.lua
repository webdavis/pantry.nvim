local is_letter = require("pantry.foyer.pins").is_letter
local is_argv = require("pantry.validate").argv

local M = {}

local defaults = function()
  return {
    limit = 9,
    width = 74,
    hint = true,
    tasks = { source = "TASKS.md", limit = 3, title = "Tasks" },
    untracked = true,
    ignored = false,
    pins = { r = "README.md", a = "AGENTS.md", t = "TASKS.md", J = "justfile" },
    actions = {},
    autoopen = true,
  }
end

local check = function(name, value, validator, message)
  vim.validate("pantry.foyer." .. name, value, validator, false, message)
end

local check_fields = function(path, values, known, optional)
  for key in pairs(values) do
    vim.validate(path .. "." .. tostring(key), key, function(name)
      return known[name] ~= nil or (optional and optional[name] == true) or false
    end, false, "a known option")
  end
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

local check_tasks = function(tasks, defaults)
  check("tasks", tasks, function(value)
    return value == false or type(value) == "table"
  end, "a table or false")
  if not tasks then
    return
  end
  check_fields("pantry.foyer.tasks", tasks, defaults, { map = true, open = true })
  check("tasks.source", tasks.source, function(value)
    return type(value) == "string" or type(value) == "function" or is_argv(value)
  end, "a file name, a list of words or a function")
  check("tasks.map", tasks.map, function_or_off, "a function")
  check("tasks.open", tasks.open, function_or_off, "a function")
  check("tasks.title", tasks.title, "string")
  check("tasks.limit", tasks.limit, integer(0))
end

local check_keys = function(pins, actions)
  check("pins", pins, function(value)
    return value == false or type(value) == "table"
  end, "a table or false")
  for key, name in pairs(pins or {}) do
    check("pins." .. tostring(key), name, function(value)
      return is_letter(key) and (value == false or type(value) == "string")
    end, "a file name or false, on one letter other than j, k and q")
  end
  check("actions", actions, "table")
  for key, action in pairs(actions) do
    local path = "actions." .. tostring(key)
    check(path, action, function(value)
      return is_letter(key) and type(value) == "table" and not (pins and pins[key])
    end, "a table on one letter other than j, k and q that no pin uses")
    check_fields("pantry.foyer." .. path, action, { desc = true, action = true })
    check(path .. ".desc", action.desc, "string")
    check(path .. ".action", action.action, "function")
  end
end

M.resolve = function(opts)
  vim.validate("pantry.foyer", opts, "table")
  local base = defaults()
  check_fields("pantry.foyer", opts, base, { enabled = true, icon = true })
  local config = vim.tbl_deep_extend("force", base, opts)
  for _, name in ipairs({ "autoopen", "hint", "untracked", "ignored" }) do
    check(name, config[name], "boolean")
  end
  check("enabled", config.enabled, function(value)
    return value == nil or type(value) == "boolean"
  end, "a boolean")
  check("width", config.width, integer(1))
  check("limit", config.limit, integer(0))
  check("icon", config.icon, function_or_off, "a function")
  check_tasks(config.tasks, base.tasks)
  check_keys(config.pins, config.actions)
  return config
end

return M

local M = {}

local defaults = {
  modes = { "n", "x", "o" },
  record = false,
  lint = { "clash" },
  menu = false,
  all = "g?",
  pause = 300,
  settle = 80,
  exclude = {},
  usage = { days = 30, rarely = 5 },
  order = { groups = false, sort = "alpha" },
  hints = true,
  symbols = true,
  groups = {},
  icons = {},
  toggles = {},
  labels = {},
  sticky = {},
  lists = {},
  allow = {},
}
local readable = { n = true, x = true, o = true, i = true, t = true }
local checks = { builtin = true, clash = true, replaced = true, undescribed = true, wait = true }

local each_one_of = function(path, list, allowed, expected)
  for index, value in ipairs(list or {}) do
    vim.validate(("%s[%d]"):format(path, index), value, function(name)
      return allowed[name] == true
    end, expected)
  end
end

local whole = function(path, value, low, high)
  vim.validate(path, value, function(number)
    return type(number) == "number" and number % 1 == 0 and number >= low and number <= high
  end, true, ("a whole number from %d to %d"):format(low, high))
end

M.resolve = function(opts)
  vim.validate("pantry.keytools", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.keytools.modes", opts.modes, vim.islist, true, "a list of modes")
  vim.validate("pantry.keytools.all", opts.all, function(key)
    return key == nil or key == false or type(key) == "string" and key ~= ""
  end, "a key or false")
  each_one_of("pantry.keytools.modes", opts.modes, readable, 'one of "n", "x", "o", "i", "t"')
  vim.validate("pantry.keytools.record", opts.record, "boolean", true)
  vim.validate("pantry.keytools.menu", opts.menu, "boolean", true)
  vim.validate("pantry.keytools.hints", opts.hints, "boolean", true)
  vim.validate("pantry.keytools.symbols", opts.symbols, function(symbols)
    return type(symbols) == "boolean" or type(symbols) == "table"
  end, true, "a boolean or a table of key names to text")
  for name, text in pairs(type(opts.symbols) == "table" and opts.symbols or {}) do
    vim.validate("pantry.keytools.symbols." .. name, text, "string")
  end
  vim.validate("pantry.keytools.groups", opts.groups, "table", true)
  for prefix, name in pairs(opts.groups or {}) do
    vim.validate("pantry.keytools.groups." .. prefix, name, "string")
  end
  vim.validate("pantry.keytools.labels", opts.labels, "table", true)
  for modes, labels in pairs(opts.labels or {}) do
    vim.validate("pantry.keytools.labels." .. modes, modes, function(given)
      return type(given) == "string" and given:match("^[nxo]+$") ~= nil
    end, 'modes from "n", "x", "o"')
    vim.validate("pantry.keytools.labels." .. modes, labels, "table")
    for keys, desc in pairs(labels) do
      vim.validate(("pantry.keytools.labels.%s.%s"):format(modes, keys), desc, "string")
    end
  end
  vim.validate("pantry.keytools.toggles", opts.toggles, "table", true)
  for keys, state in pairs(opts.toggles or {}) do
    vim.validate("pantry.keytools.toggles." .. keys, state, "function")
  end
  vim.validate("pantry.keytools.icons", opts.icons, "table", true)
  for keys, icon in pairs(opts.icons or {}) do
    vim.validate("pantry.keytools.icons." .. keys, icon, function(given)
      return type(given) == "table" and type(given[1]) == "string" and (given[2] == nil or type(given[2]) == "string")
    end, "a glyph and an optional highlight group")
  end
  vim.validate("pantry.keytools.lists", opts.lists, "table", true)
  for keys, list in pairs(opts.lists or {}) do
    vim.validate("pantry.keytools.lists." .. keys, list, function(given)
      return given == "buffers" or given == "windows"
    end, '"buffers" or "windows"')
  end
  whole("pantry.keytools.pause", opts.pause, 0, 5000)
  whole("pantry.keytools.settle", opts.settle, 0, 1000)
  vim.validate("pantry.keytools.lint", opts.lint, vim.islist, true, "a list of check names")
  each_one_of("pantry.keytools.lint", opts.lint, checks, 'one of "builtin", "clash", "replaced", "undescribed", "wait"')
  for _, name in ipairs({ "exclude", "allow", "sticky" }) do
    vim.validate("pantry.keytools." .. name, opts[name], vim.islist, true, "a list of keys")
    for index, key in ipairs(opts[name] or {}) do
      vim.validate(("pantry.keytools.%s[%d]"):format(name, index), key, "string")
    end
  end
  vim.validate("pantry.keytools.usage", opts.usage, "table", true)
  local usage = opts.usage or {}
  whole("pantry.keytools.usage.days", usage.days, 1, 365)
  whole("pantry.keytools.usage.rarely", usage.rarely, 1, 1000)
  vim.validate("pantry.keytools.usage.file", usage.file, "string", true)
  vim.validate("pantry.keytools.order", opts.order, "table", true)
  local order = opts.order or {}
  vim.validate("pantry.keytools.order.groups", order.groups, "boolean", true)
  vim.validate("pantry.keytools.order.sort", order.sort, function(sort)
    return sort == "alpha" or sort == "use"
  end, true, '"alpha" or "use"')
  return vim.tbl_deep_extend("force", defaults, opts)
end

M.toggle = function(keys, state)
  vim.validate("pantry.keytools.toggle", keys, "string")
  vim.validate("pantry.keytools.toggles." .. keys, state, "function")
end

return M

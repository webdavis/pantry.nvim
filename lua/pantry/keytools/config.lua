local M = {}

local defaults = {
  modes = { "n", "x", "o" },
  record = false,
  lint = { "clash" },
  menu = false,
  pause = 300,
  settle = 80,
  exclude = {},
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

M.resolve = function(opts)
  vim.validate("pantry.keytools", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.keytools.modes", opts.modes, vim.islist, true, "a list of modes")
  each_one_of("pantry.keytools.modes", opts.modes, readable, 'one of "n", "x", "o", "i", "t"')
  vim.validate("pantry.keytools.record", opts.record, "boolean", true)
  vim.validate("pantry.keytools.menu", opts.menu, "boolean", true)
  vim.validate("pantry.keytools.pause", opts.pause, function(pause)
    return type(pause) == "number" and pause % 1 == 0 and pause >= 0 and pause <= 5000
  end, true, "a whole number from 0 to 5000")
  vim.validate("pantry.keytools.lint", opts.lint, vim.islist, true, "a list of check names")
  each_one_of("pantry.keytools.lint", opts.lint, checks, 'one of "builtin", "clash", "replaced", "undescribed", "wait"')
  vim.validate("pantry.keytools.exclude", opts.exclude, vim.islist, true, "a list of keys")
  for index, key in ipairs(opts.exclude or {}) do
    vim.validate(("pantry.keytools.exclude[%d]"):format(index), key, "string")
  end
  return vim.tbl_deep_extend("force", defaults, opts)
end

return M

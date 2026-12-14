local strings = require("pantry.validate").strings

local M = {}

local defaults = {
  position = true,
  hints = false,
  numbers = false,
  badge = false,
  scrollbar = false,
  folds = true,
  preview = true,
  complete = false,
  wrap_notice = true,
  list = true,
  scope = true,
  skip = { "qf" },
  native_count = false,
}

local shapes = {
  scrollbar = { min_width = 80, min_height = 10 },
  scope = { syntax = true, here = true },
}

local size = function(value)
  return type(value) == "number" and value >= 0 and value < math.huge
end

local exists = function(value)
  return value ~= nil
end

local known = function(path, value, defaults_of)
  for name in pairs(value) do
    vim.validate(path .. "." .. tostring(name), defaults_of[name], exists, "a known option")
  end
end

local validate = function(opts)
  vim.validate("pantry.search", opts, "table")
  known("pantry.search", opts, vim.tbl_extend("force", defaults, { enabled = true }))
  for name, value in pairs(opts) do
    if name ~= "skip" then
      vim.validate("pantry.search." .. name, value, shapes[name] and { "boolean", "table" } or "boolean")
    end
  end
  vim.validate("pantry.search.skip", opts.skip, strings, true, "a list of filetypes")
  if type(opts.scrollbar) == "table" then
    known("pantry.search.scrollbar", opts.scrollbar, shapes.scrollbar)
    vim.validate(
      "pantry.search.scrollbar.min_width",
      opts.scrollbar.min_width,
      size,
      true,
      "a finite number of at least 0"
    )
    vim.validate(
      "pantry.search.scrollbar.min_height",
      opts.scrollbar.min_height,
      size,
      true,
      "a finite number of at least 0"
    )
  end
  if type(opts.scope) == "table" then
    known("pantry.search.scope", opts.scope, shapes.scope)
    vim.validate("pantry.search.scope.syntax", opts.scope.syntax, "boolean", true)
    vim.validate("pantry.search.scope.here", opts.scope.here, "boolean", true)
  end
end

M.resolve = function(opts)
  validate(opts)
  local resolved = vim.tbl_extend("force", vim.deepcopy(defaults), opts)
  for name, shape in pairs(shapes) do
    local value = resolved[name]
    if value == true then
      resolved[name] = vim.deepcopy(shape)
    elseif value then
      resolved[name] = vim.tbl_extend("force", shape, value)
    end
  end
  return resolved
end

M.toggle = function(config, piece, kept)
  if config[piece] ~= false then
    kept[piece] = config[piece]
    config[piece] = false
  else
    config[piece] = kept[piece] or M.resolve({ [piece] = true })[piece]
  end
  return config[piece] ~= false
end

return M

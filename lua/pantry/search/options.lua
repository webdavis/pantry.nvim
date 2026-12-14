local M = {}

local defaults = {
  position = true,
  hints = false,
  numbers = false,
  badge = true,
  scrollbar = { min_width = 80, min_height = 10 },
  folds = true,
  preview = true,
  complete = true,
  wrap_notice = true,
  list = true,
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
    local path = "pantry.search." .. name
    vim.validate(path, value, type(defaults[name]) == "table" and { "boolean", "table" } or "boolean")
  end
  if type(opts.scrollbar) == "table" then
    known("pantry.search.scrollbar", opts.scrollbar, defaults.scrollbar)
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
    known("pantry.search.scope", opts.scope, defaults.scope)
    vim.validate("pantry.search.scope.syntax", opts.scope.syntax, "boolean", true)
    vim.validate("pantry.search.scope.here", opts.scope.here, "boolean", true)
  end
end

M.resolve = function(opts)
  validate(opts)
  local resolved = vim.deepcopy(defaults)
  for name, value in pairs(opts) do
    local default = defaults[name]
    if type(default) == "table" and type(value) == "table" then
      resolved[name] = vim.tbl_extend("force", default, value)
    elseif not (type(default) == "table" and value == true) then
      resolved[name] = value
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

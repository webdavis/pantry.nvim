local M = {}

M.enabled = {}

local turn_off = function(name)
  local jar = require("pantry." .. name)
  if jar.disable then
    jar.disable()
  end
  M.enabled[name] = nil
end

local set_up = function(name, opts)
  local ok, err = pcall(require("pantry." .. name).setup, opts)
  if not ok then
    turn_off(name)
    error(err, 0)
  end
  M.enabled[name] = true
end

M.setup = function(config)
  vim.validate("pantry", config, "table", true)
  config = config or {}
  for name, opts in pairs(config) do
    vim.validate("pantry." .. name, opts, "table")
    vim.validate("pantry." .. name .. ".enabled", opts.enabled, "boolean", true)
  end
  local failures = {}
  for name, opts in pairs(config) do
    if opts.enabled ~= false then
      local ok, err = pcall(set_up, name, opts)
      if not ok then
        table.insert(failures, ("%s: %s"):format(name, type(err) == "string" and err or vim.inspect(err)))
      end
    elseif M.enabled[name] then
      turn_off(name)
    end
  end
  if #failures > 0 then
    table.sort(failures)
    error("pantry.setup failed:\n" .. table.concat(failures, "\n"), 0)
  end
end

return M

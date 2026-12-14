local M = {}

M.enabled = {}

local turn_off = function(jar, name)
  M.enabled[name] = nil
  if jar.disable then
    jar.disable()
  end
end

M.setup = function(config)
  vim.validate("pantry", config, "table", true)
  config = config or {}
  for name, opts in pairs(config) do
    vim.validate("pantry." .. name, opts, "table")
    vim.validate("pantry." .. name .. ".enabled", opts.enabled, "boolean", true)
  end
  local failures = {}
  local try = function(name, run, ...)
    local ok, result = pcall(run, ...)
    if not ok then
      table.insert(failures, ("%s: %s"):format(name, type(result) == "string" and result or vim.inspect(result)))
    end
    return ok, result
  end
  local names = vim.tbl_keys(config)
  table.sort(names, function(a, b)
    if (a == "messages") ~= (b == "messages") then
      return a == "messages"
    end
    return a < b
  end)
  for _, name in ipairs(names) do
    local opts = config[name]
    if opts.enabled ~= false then
      local found, jar = try(name, require, "pantry." .. name)
      if found and try(name, jar.setup, opts) then
        M.enabled[name] = true
      elseif found then
        try(name, turn_off, jar, name)
      end
    elseif M.enabled[name] then
      try(name, turn_off, require("pantry." .. name), name)
    end
  end
  if #failures > 0 then
    table.sort(failures)
    error("pantry.setup failed:\n" .. table.concat(failures, "\n"), 0)
  end
end

return M

local folders = require("pantry.folders")
local option_key = require("pantry.yamlect.option_key")

local M = {}
local prefix = "pantry.yamlect"
local option_types = { enabled = "boolean", types = "table", rules = "function", trusted_folders = "table" }

M.new = function(deps)
  local new_catalog, compile_rules = deps.new_catalog, deps.compile_rules
  return function(opts)
    vim.validate(prefix, opts, "table", true)
    opts = opts or {}
    for key, value in pairs(opts) do
      local expected = option_types[key]
      local path = prefix .. option_key(key)
      if not expected then
        error(path .. ": unknown option", 0)
      end
      vim.validate(path, value, expected)
    end
    local trusted, missing = folders.resolve(prefix .. ".trusted_folders", opts.trusted_folders or {}, deps.fs, deps.uv)

    local catalog, problem = new_catalog(opts.types)
    if not catalog then
      error(prefix .. ".types" .. problem, 0)
    end

    local factory = opts.rules
    local compiled
    if factory then
      local path = prefix .. ".rules"
      local ok, list = pcall(factory, catalog.types)
      if not ok then
        error(path .. ": " .. tostring(list), 0)
      end
      compiled = compile_rules(list, function(value)
        return catalog:name(value)
      end, path)
    end
    return {
      catalog = catalog,
      rules = compiled,
      trusted_folders = trusted,
      missing_trusted_folders = missing,
    }
  end
end

return M

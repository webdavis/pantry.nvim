local option_key = require("pantry.yamlect.option_key")
local project_path = require("pantry.yamlect.project_path")

local M = {}
local prefix = "pantry.yamlect"
local option_types = { enabled = "boolean", types = "table", rules = "function", trusted_folders = "table" }

local function trusted_folders(folders, fs, uv)
  local path = prefix .. ".trusted_folders"
  vim.validate(path, folders, vim.islist, "a list of folders")
  local resolved, missing = {}, {}
  for index, folder in ipairs(folders) do
    local entry = ("%s[%d]"):format(path, index)
    vim.validate(entry, folder, "string")
    local expanded = fs.normalize(folder, { expand_env = false })
    vim.validate(entry, folder, function(value)
      local home = value == "~" or vim.startswith(value, "~/")
      return value ~= "" and (home or not vim.startswith(value, "~")) and vim.fn.isabsolutepath(expanded) == 1
    end, "an absolute folder path or a path starting with ~/")
    local real, _, code = project_path.canonical(fs, uv.fs_realpath, expanded)
    if code == "ENOENT" then
      missing[#missing + 1] = folder
    else
      vim.validate(entry, folder, function()
        local stat = real and uv.fs_stat(real)
        return stat and stat.type == "directory"
      end, "a directory")
      resolved[#resolved + 1] = real
    end
  end
  return resolved, missing
end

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
    local folders, missing = trusted_folders(opts.trusted_folders or {}, deps.fs, deps.uv)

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
      trusted_folders = folders,
      missing_trusted_folders = missing,
    }
  end
end

return M

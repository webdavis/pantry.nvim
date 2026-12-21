local M = {}

M.readme_path = function(dir)
  for _, name in ipairs({ "README.md", "readme.md", "Readme.md", "README.markdown" }) do
    local path = vim.fs.joinpath(dir, name)
    if vim.uv.fs_stat(path) then
      return path
    end
  end
end

M.readme = function(dir)
  local path = M.readme_path(dir)
  return path and table.concat(vim.fn.readfile(path), "\n") or ""
end

M.author_tag = function(dir)
  local page = vim.fn.sort(vim.fn.globpath(vim.fs.joinpath(dir, "doc"), "*.txt", false, true))[1]
  return page and vim.fn.readfile(page, "", 1)[1]:match("%*([^*%s]+)%*") or nil
end

local loaded = function(dir)
  local real = (vim.uv.fs_realpath(dir) or dir) .. "/"
  return vim.iter(vim.fn.getscriptinfo()):any(function(script)
    local name = vim.fs.normalize(script.name)
    return vim.startswith(name, dir .. "/") or vim.startswith(name, real)
  end)
end

local sources = function(dir)
  local files = {}
  for _, folder in ipairs({ "plugin", "lua", "ftplugin" }) do
    for _, path in ipairs(vim.fn.globpath(vim.fs.joinpath(dir, folder), "**/*.{lua,vim}", false, true)) do
      files[#files + 1] = { path = path, text = table.concat(vim.fn.readfile(path), "\n") }
    end
  end
  return files
end

M.commands = function(name, dir)
  if loaded(dir) then
    local records = require("pantry.helptools.adapters.live_commands")()
    local real = vim.uv.fs_realpath(dir) or dir
    return require("pantry.helptools.core.live_commands")(records, { { plugin = name, dir = real } }).groups[1].rows
  end
  return require("pantry.helptools.core.commands")(sources(dir)).rows
end

local main_of = function(name)
  local way = require("pantry.helptools.core.defaults_ways")[name]
  return way and way.main or (name:gsub("%.nvim$", ""):gsub("^nvim%-", ""))
end

M.functions = function(name, dir)
  local main = main_of(name)
  local base = vim.fs.joinpath(dir, "lua", (main:gsub("%.", "/")))
  local file = vim.uv.fs_stat(base .. "/init.lua") and base .. "/init.lua" or base .. ".lua"
  local text = vim.uv.fs_stat(file) and table.concat(vim.fn.readfile(file), "\n") or ""
  local ok, module = false, nil
  if loaded(dir) then
    ok, module = pcall(require, main)
  end
  if not ok or type(module) ~= "table" then
    return require("pantry.helptools.core.functions")(text)
  end
  local names = {}
  for key, value in pairs(module) do
    if type(key) == "string" and type(value) == "function" then
      names[#names + 1] = key
    end
  end
  return require("pantry.helptools.core.functions")(text, names)
end

local default_rows = function(way, dir)
  local defaults = require("pantry.helptools.adapters.defaults")
  if way.way == "fresh" then
    return defaults.fresh_rows(dir, way.main, way.module)
  end
  local ok, values = pcall(function()
    if way.way == "schema" then
      return defaults.schema(way.module, way.field)
    end
    local sections = {}
    for _, section in ipairs(way.sections) do
      sections[section] = defaults.field(way.module .. "." .. section, way.field)
    end
    return sections
  end)
  return ok and require("pantry.helptools.core.settings")(values) or nil
end

M.settings = function(name, dir)
  local way = require("pantry.helptools.core.defaults_ways")[name]
  local rows = way and default_rows(way, dir)
  local live = rows and package.loaded[way.main or main_of(name)] and pcall(require, way.module)
  if not live then
    return rows
  end
  local current = require(way.module)
  if way.way == "schema" then
    current = current.config
  elseif way.way == "sections" then
    current = vim.iter(way.sections):fold({}, function(all, section)
      all[section] = current[section]
      return all
    end)
  end
  return require("pantry.helptools.core.yours")(rows, current or {})
end

M.config_text = function()
  local folder = vim.fn.stdpath("config")
  local files = vim.fn.globpath(folder, "**/*.{lua,vim}", false, true)
  return table.concat(
    vim.tbl_map(function(path)
      return table.concat(vim.fn.readfile(path), "\n")
    end, files),
    "\n"
  )
end

M.remote = function(dir)
  local run = vim.system({ "git", "-C", dir, "remote", "get-url", "origin" }, { text = true }):wait()
  return run.code == 0 and vim.trim(run.stdout) or nil
end

return M

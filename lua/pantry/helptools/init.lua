local M = {}

local plugin_dir = function(name)
  for _, path in ipairs(vim.api.nvim_list_runtime_paths()) do
    if vim.fs.basename(path) == name then
      return vim.fs.normalize(path)
    end
  end
end

M.build = function(name, dir)
  dir = dir and vim.fs.normalize(dir) or plugin_dir(name)
  if not dir then
    return nil
  end
  local plugin = require("pantry.helptools.adapters.plugin")
  local lines = require("pantry.helptools.core.page")({
    readme = function()
      return plugin.readme(dir)
    end,
    commands = function()
      return plugin.commands(name, dir)
    end,
    settings = function()
      return plugin.settings(name, dir)
    end,
  })(name)
  return require("pantry.helptools.adapters.help_folder").write(name, lines)
end

return M

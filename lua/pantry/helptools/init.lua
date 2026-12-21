local M = {}

local plugin_dir = function(name)
  for _, path in ipairs(vim.api.nvim_list_runtime_paths()) do
    if vim.fs.basename(path) == name then
      return vim.fs.normalize(path)
    end
  end
end

local lists_file = function(name)
  return require("pantry.helptools.adapters.state_file")("lists/" .. name .. ".json")
end

M.build = function(name, dir)
  dir = dir and vim.fs.normalize(dir) or plugin_dir(name)
  if not dir then
    return nil
  end
  local plugin = require("pantry.helptools.adapters.plugin")
  local author = plugin.author_tag(dir)
  local data = {
    commands = plugin.commands(name, dir),
    settings = plugin.settings(name, dir),
    functions = plugin.functions(name, dir),
  }
  local lines = require("pantry.helptools.core.page")({
    readme = function()
      return plugin.readme(dir)
    end,
    commands = function()
      return data.commands
    end,
    author = function()
      return author
    end,
    settings = function()
      return data.settings
    end,
    functions = function()
      return data.functions
    end,
  })(name)
  local file, other = name, name .. "-reference"
  if author then
    file, other = other, file
  end
  local whats_new, lists = require("pantry.helptools.core.whats_new"), lists_file(name)
  lists.write(whats_new.rebuilt(lists.read(), whats_new.lists(data)))
  return require("pantry.helptools.adapters.help_folder").write(file, lines, other)
end

local buildable = function(path, skip)
  local plugin = require("pantry.helptools.adapters.plugin")
  local code = vim.uv.fs_stat(vim.fs.joinpath(path, "lua")) or vim.uv.fs_stat(vim.fs.joinpath(path, "plugin"))
  return code ~= nil
    and not vim.startswith(path, vim.env.VIMRUNTIME)
    and not vim.tbl_contains(skip, vim.uv.fs_realpath(path) or path)
    and plugin.readme_path(path) ~= nil
end

M.build_all = function()
  local repo = vim.fs.root(vim.fn.getcwd(), ".git")
  local skip = {
    vim.fn.stdpath("config"),
    require("pantry.helptools.adapters.help_folder").path(),
    repo and vim.uv.fs_realpath(repo),
  }
  local built = {}
  for _, path in ipairs(vim.api.nvim_list_runtime_paths()) do
    if buildable(path, skip) then
      built[#built + 1] = M.build(vim.fs.basename(path), path)
    end
  end
  return built
end

M.topics = function()
  return require("pantry.helptools.core.topics")(require("pantry.helptools.adapters.help_folder").pages())
end

M.search = function(query)
  return require("pantry.helptools.core.search")(require("pantry.helptools.adapters.help_folder").pages(), query)
end

local counted
local counter = function()
  if not counted then
    local file = require("pantry.helptools.adapters.state_file")("commands.json")
    local config = vim.fs.normalize(vim.fn.stdpath("config")) .. "/"
    local commands = require("pantry.helptools.adapters.live_commands")
    local owned = require("pantry.helptools.core.command_owners")(commands, config)
    counted = require("pantry.helptools.core.command_counter")(file, owned)
  end
  return counted
end

M.plugin = function(name)
  local dir = plugin_dir(name)
  if not dir then
    return nil
  end
  local plugin = require("pantry.helptools.adapters.plugin")
  local data = {
    commands = plugin.commands(name, dir),
    settings = plugin.settings(name, dir),
    functions = plugin.functions(name, dir),
    web = require("pantry.helptools.core.web")(plugin.remote(dir)),
    keys = require("pantry.helptools.core.plugin_keys")(package.loaded["pantry.keytools"], name),
  }
  data.new = require("pantry.helptools.core.whats_new").new(lists_file(name).read())
  data.unused = require("pantry.helptools.core.unused")(data, counter().counts(), plugin.config_text())
  return data
end

M.store = function()
  return require("pantry.helptools.core.store")(require("pantry.helptools.adapters.state_file")("store.json"))
end

M.setup = function()
  local group = vim.api.nvim_create_augroup("pantry.helptools", {})
  vim.api.nvim_create_autocmd("PackChanged", {
    group = group,
    callback = function(event)
      if event.data.kind == "install" or event.data.kind == "update" then
        M.build(event.data.spec.name, event.data.path)
      end
    end,
  })
  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = group,
    callback = function()
      if vim.v.event.cmdtype == ":" and not vim.v.event.abort then
        counter().ran(vim.fn.getcmdline())
      end
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      counter().save()
    end,
  })
end

return M

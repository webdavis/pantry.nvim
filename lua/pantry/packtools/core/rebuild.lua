local due = require("pantry.packtools.core.due")

local M = {}

M.new = function(ports, plugins)
  local rebuild = {}

  local path_of = function(entry)
    if entry.dir then
      return entry.dir
    end
    local plugin = plugins.installed()[entry.name]
    return plugin and plugin.path
  end

  rebuild.builds = function()
    return vim.deepcopy(ports.builds.rows())
  end

  rebuild.due = function()
    return vim.tbl_map(function(build)
      return vim.deepcopy(ports.builds.start(build.entry, build.path))
    end, due(ports.entries(), plugins.installed(), ports.succeeded()))
  end

  rebuild.build = function(name)
    local entry = vim.iter(ports.entries()):find(function(listed)
      return listed.name == name
    end)
    if not (entry and entry.build) then
      return { { plugin = name, state = "failed", output = "has no build step in the list" } }
    end
    local path = path_of(entry)
    if not path then
      return { { plugin = name, state = "failed", output = "is not installed" } }
    end
    return { vim.deepcopy(ports.builds.start(entry, path)) }
  end

  return rebuild
end

return M

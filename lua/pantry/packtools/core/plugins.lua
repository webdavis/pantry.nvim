local M = {}

M.new = function(ports)
  local plugins = {}

  plugins.installed = function()
    local found = ports.pack.get(nil, { info = false })
    local heads = ports.heads(vim.tbl_map(function(plugin)
      return plugin.path
    end, found))
    local by_name, order = {}, {}
    for _, plugin in ipairs(found) do
      plugin.rev = heads[plugin.path]
      by_name[plugin.spec.name] = plugin
      order[#order + 1] = plugin.spec.name
    end
    return by_name, order
  end

  plugins.revisions = function()
    local revs = {}
    for name, plugin in pairs((plugins.installed())) do
      revs[name] = plugin.rev
    end
    return revs
  end

  plugins.locked = function()
    local revs = {}
    for _, plugin in ipairs(ports.pack.get(nil, { info = false })) do
      revs[plugin.spec.name] = plugin.rev
    end
    return revs
  end

  plugins.unlisted = function()
    local by_name, order = plugins.installed()
    local listed = {}
    for _, entry in ipairs(ports.entries()) do
      listed[entry.name] = true
    end
    local left = {}
    for _, name in ipairs(order) do
      if not listed[name] then
        left[#left + 1] = by_name[name]
      end
    end
    return left
  end

  return plugins
end

return M

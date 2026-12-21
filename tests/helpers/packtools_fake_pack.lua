return function(installed)
  local pack = { calls = {}, after = {}, reverts = {} }
  pack.get = function(names, opts)
    pack.calls[#pack.calls + 1] = { "get", names, opts }
    local found = {}
    for name, plugin in vim.spairs(installed) do
      found[#found + 1] = {
        active = plugin.active or false,
        path = "/pack/" .. name,
        rev = plugin.lock,
        spec = { name = name, src = plugin.src },
      }
    end
    return found
  end
  pack.update = function(names, opts)
    pack.calls[#pack.calls + 1] = { "update", names, opts }
    for name, rev in pairs(pack.after) do
      installed[name].rev = rev
    end
    if pack.fail then
      error(pack.fail, 0)
    end
  end
  pack.del = function(names, opts)
    pack.calls[#pack.calls + 1] = { "del", names, opts }
    for _, name in ipairs(names) do
      installed[name] = nil
    end
    if pack.fail then
      error(pack.fail, 0)
    end
  end
  return pack
end
